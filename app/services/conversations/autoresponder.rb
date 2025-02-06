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
      comments = conversation
                 .comments
                 .where(creator_type: Admin.name)
                 .where.not(comment_type: 'sam')
                 .or(
                   conversation
                     .comments
                     .where(creator_type: Admin.name)
                     .where(comment_type: nil)
                 )
      if conversation.source_type == PersonApplication.name
        # throw out the first admin comment b/c we know thats from the MR origination
        first_comment = conversation.comments.where(creator: Admin.system_account).first
        comments = comments.where.not(id: first_comment&.id)
      end

      comments.order(:id).last
    end

    def sam_online?
      ENV['SAM_ONLINE'] == 'true'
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

      if sam_online? && !conversation.sam_disabled_at.present? && !last_user_comment.asset_key.present?
        send_to_sam
      else
        if in_admin_control? || conversation.received_helpdesk_autoresponse.present?
          return false
        end

        respond_with_default
        conversation.update(received_helpdesk_autoresponse: Time.current)
      end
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
  end
end
