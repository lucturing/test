module Conversations
  class Autoresponder
    attr_reader :conversation, :errors, :comments

    def initialize(conversation:)
      @conversation = conversation
      @comments = []
      @errors = []
    end

    def last_user_comment
      @last_user_comment ||=
        conversation.comments.where(creator_type: User.name).order(:id).last
    end

    def last_admin_comment
      conversation
        .comments
        .where(creator_type: Admin.name)
        .where.not(comment_type: 'sam')
        .or(
          conversation
            .comments
            .where(creator_type: Admin.name)
            .where(comment_type: nil)
        )
        .order(:id)
        .last
    end

    def sam_online?
      ENV['SAM_ONLINE'] == 'true'
    end

    def sam_conversational_enabled?
      last_user_comment.creator.team_member?
    end

    # If Any admin (system or real zeta employee) has commented within the last N hours,
    # dont send an auto responder.
    def in_admin_control?
      if last_admin_comment &&
           last_admin_comment.created_at.after?(12.hours.ago)
        true
      else
        false
      end
    end

    def process
      unless conversation.helpdesk &&
               conversation.code.in?(
                 [Conversation::SUPPORT_CODE, Conversation::LOCKED_CODE]
               )
        return false
      end

      return false if conversation.received_helpdesk_autoresponse.present?

      if account_close_request?
        return false if in_admin_control?
        respond_with_closing_instructions
        conversation.update(received_helpdesk_autoresponse: Time.current)
      elsif name_change_request?
        return false if in_admin_control?
        respond_with_name_change_instructions
        conversation.update(received_helpdesk_autoresponse: Time.current)
      elsif eligible_for_sam?
        return false if conversation.sam_disabled_at.present?
        if sam_conversational_enabled?
          # allow it to conversationally happen for teammembers.
          send_to_sam
        else
          return false if in_admin_control?
          send_to_sam
          conversation.update(received_helpdesk_autoresponse: Time.current)
        end
      else
        return false if in_admin_control?
        respond_with_default
        conversation.update(received_helpdesk_autoresponse: Time.current)
      end
    end

    def account_close_request?
      conversation.subject.match? /^close .+ account$/i
    end

    def name_change_request?
      conversation.subject.match? /legal name change/i
    end

    def eligible_for_sam?
      sam_online? && last_admin_comment.nil? && last_user_comment &&
        (
          ENV.fetch('SAM_AUTO_RESPONDER_ENABLED', 'false') == 'true' ||
            last_user_comment.creator.is_cab? ||
            last_user_comment.creator.team_member?
        )
    end

    def send_to_sam
      last_user_comment.update(flagged_for_sam: true)
      Sam::SenderJob.perform_later(comment_id: last_user_comment.id)
    end

    def respond_with_default
      msg =
        "Thanks for your message #{
          last_user_comment.creator.first_name
        }! I'll get back to you within a business day or less. Meanwhile, you might find a quick answer in our frequently asked questions."
      @comments <<
        conversation.comments.create(
          body: msg,
          creator: Admin.system_account,
          skip_notifications: true,
          skip_subscription_update: true
        )

      @comments <<
        conversation.comments.create(
          body: 'See our FAQs',
          creator: Admin.system_account,
          skip_notifications: true,
          link_target: 'https://www.askzeta.com/help',
          skip_subscription_update: false
        )
    end

    def respond_as_sam
      msg =
        "I'll have your Concierge get back to you within a business day or less. Meanwhile you might find a quick answer in our frequently asked questions."
      @comments <<
        conversation.comments.create(
          body: msg,
          creator: Admin.system_account,
          skip_notifications: true,
          skip_subscription_update: true
        )

      @comments <<
        conversation.comments.create(
          body: 'See our FAQs',
          creator: Admin.system_account,
          skip_notifications: true,
          link_target: 'https://www.askzeta.com/help',
          skip_subscription_update: false
        )
    end

    def respond_with_name_change_instructions
      msg = <<~MSG
      Hi #{last_user_comment.creator.first_name}, for your security, we’ll need more information to change your legal name. **Please send us a photo of one of the following docs:**
      * Marriage certificate
      * Divorce papers
      * Court-issued name change document
      * Valid government ID
      MSG
      @comments <<
        conversation.comments.create(
          body: msg,
          creator: Admin.system_account,
          skip_notifications: true,
          skip_subscription_update: false
        )
    end

    def respond_with_closing_instructions
      msg = <<~MSG
      We're sorry to see you go. Be on the lookout here for next steps from us to help you close the account. Your concierge will reach out to assist within 1 business day.
      \nIn the meantime, here are some tips and suggestions to help make the account closure process go smoothly:
          \n- To close the account, the balance must be at $0. If there are any funds still in the account, please transfer them out. 
          We will not be able to close the account until the balance has been brought to $0.
          \n- Please let us know about your experience with us and why you’ve decided to close your account. 
      If there’s anything we can do to help you achieve your financial goals, we are all ears! We love receiving feedback - many of the features you have seen on your Zeta account came directly from our users.
      \nAgain, please keep the app installed and be on the look out for additional follow up from your Concierge here with next steps to close the account. Thanks! :)
      MSG
      @comments <<
        conversation.comments.create(
          body: msg,
          creator: Admin.system_account,
          skip_notifications: true,
          skip_subscription_update: false
        )
    end
  end
end
