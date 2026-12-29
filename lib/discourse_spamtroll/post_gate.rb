# frozen_string_literal: true

module DiscourseSpamtroll
  class PostGate
    def self.call(manager)
      return unless eligible?(manager)

      # Preserve native approval requirements and their explanations before scanning.
      native = NewPostManager.default_handler(manager)
      return native if native

      args = manager.args
      content = [args[:title], args[:raw]].compact.join("\n\n")

      # Content over the scan limit cannot be classified at all. Fail closed
      # to human review rather than publishing it unscanned, so padding a
      # post past the limit can never bypass moderation.
      if content.bytesize > Client::MAX_CONTENT_BYTES
        Rails.logger.warn("Spamtroll oversized content queued for review")
        return manager.enqueue(:spamtroll_spam)
      end

      payload = { content: content, source: "comment" }
      payload[:email] = manager.user.email if SiteSetting.spamtroll_send_author_email
      if SiteSetting.spamtroll_send_author_ip
        ip_address = author_ip(manager)
        payload[:ip_address] = ip_address if ip_address
      end
      verdict = Client.scan(payload, api_key: SiteSetting.spamtroll_api_key)
      return unless verdict
      Rails.logger.debug("Spamtroll scan verdict=#{verdict[:status]} score=#{verdict[:score]}")
      return unless verdict[:status] == "blocked" ||
        (verdict[:status] == "suspicious" && SiteSetting.spamtroll_review_suspicious)

      manager.enqueue(:spamtroll_spam)
    rescue StandardError => error
      # The gate itself must never break posting: DB/guardian outages and any
      # other unexpected failure fall through to native posting/moderation.
      # Only the exception class is logged, never keys, content or identities.
      Rails.logger.warn("Spamtroll post gate unavailable (#{error.class.name})")
      nil
    end

    def self.eligible?(manager)
      return false unless SiteSetting.spamtroll_enabled && !SiteSetting.spamtroll_api_key.to_s.strip.empty?
      user = manager.user
      return false unless user && !user.staff? && user.trust_level <= SiteSetting.spamtroll_max_trust_level
      args = manager.args
      return false if args[:import_mode] || args[:skip_validations] || args[:reviewed_queued_post]
      return false if args[:archetype] == Archetype.private_message
      return false unless args[:raw].is_a?(String) && !args[:raw].strip.empty?

      if args[:topic_id]
        topic = Topic.find_by(id: args[:topic_id])
        return false unless topic && !topic.private_message? && user.guardian.can_create_post_on_topic?(topic)
        category = topic.category
      else
        category = Category.find_by(id: args[:category]) if args[:category]
        return false if category && !user.guardian.can_create_topic_on_category?(category)
      end
      return false if category&.read_restricted

      true
    end

    # PostsController#create_params puts the current request IP into the
    # NewPostManager args. Only that address is sent; requests without one
    # (email replies, MCP, other internal paths) omit the field instead of
    # falling back to a stored address. Imports, API calls (marked by
    # PostsController with first_post_checks/advance_draft false), the system
    # user and admin impersonation (User#is_impersonating is set by
    # UserAuthToken#impersonated_user) can carry a server or another user's
    # address, so they omit it too. Blank addresses are never sent.
    def self.author_ip(manager)
      args = manager.args
      return if args[:import_mode] || api_request?(args)

      user = manager.user
      return if user.nil? || user.is_system_user? || user.is_impersonating

      address = args[:ip_address].to_s.strip
      return nil if address.empty?

      address
    end

    def self.api_request?(args)
      args[:first_post_checks] == false || args[:advance_draft] == false
    end
    private_class_method :api_request?
  end
end
