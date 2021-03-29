module Mutations
  class CreateComment < BaseMutation
    description 'Creates a comment and its conversation'

    field :comments, [Types::CommentType], null: true
    field :errors, [Types::ErrorType], null: true

    argument :source_id,
             ID,
             required: false,
             description:
               'Should be present with sourceId when leaving a comment outside of an existing conversation'
    argument :source_type,
             String,
             required: false,
             description:
               'Should be present with sourceType when leaving a comment outside of an existing conversation'
    argument :body,
             String,
             required: true, description: 'The comment that should be saved.'
    argument :conversation_id,
             ID,
             required: false,
             description:
               'Should be present when replying to an established convo.'
    argument :user_ids,
             [ID],
             required: false,
             description:
               'IDs of users that should be involved in the conversation'
    argument :helpdesk,
             Boolean,
             required: false,
             description: 'If this conversation includes Zeta support'
    argument :chat_enabled,
             Boolean,
             required: false,
             description:
               'If this conversation should appear in the messaging center'
    argument :subject,
             String,
             required: false,
             description: 'The subject of a conversation if needed'

    def resolve(
      source_id: nil,
      source_type: nil,
      body:,
      conversation_id: nil,
      helpdesk: false,
      user_ids: [],
      chat_enabled: nil,
      subject: nil
    )
      unless current_user
        return(
          OpenStruct.new(
            comments: [], errors: [error_response('user', 'must be signed in')]
          )
        )
      end
      comment = nil

      if source_type.present? && source_id.present?
        source = source_type.constantize.find_by(id: source_id)
        unless source
          return(
            OpenStruct.new(
              comments: [],
              errors: [
                error_response(
                  'source_id',
                  "could not be found for #{source_type}"
                )
              ]
            )
          )
        end

        unless source.respond_to?(:can_be_commented_on_by?) &&
                 source.can_be_commented_on_by?(current_user)
          return(
            OpenStruct.new(
              comments: [],
              errors: [
                error_response('source_type', 'is not eligible for comments')
              ]
            )
          )
        end

        convo =
          if conversation_id.present?
            Conversation.find_by(id: conversation_id)
          else
            source.conversation
          end

        if convo && !convo.user_ids.include?(current_user.id)
          return(
            OpenStruct.new(
              comments: [],
              errors: [
                error_response('user', 'cannot participate in the conversation')
              ]
            )
          )
        end

        if convo.nil?
          convo =
            Conversation.create(
              source_id: source.id,
              source_type: source.class,
              chat_enabled: chat_enabled || body.include?('@'),
              subject: source.convo_title,
              helpdesk: helpdesk,
              code:
                if helpdesk
                  Conversation::SUPPORT_CODE
                else
                  Conversation::GENERAL_CODE
                end
            )
          (user_ids.map(&:to_i) + [current_user.id]).uniq
            .map do |participant_id|
            convo.user_conversations.create(user_id: participant_id)
          end
        elsif convo
          # escalates it to the messaging center & makes sure both users can see it
          convo.update(chat_enabled: true) if body.include?('@') || chat_enabled
        end

        comment =
          Comment.create(body: body, creator: current_user, conversation: convo)
      elsif conversation_id.present?
        convo = Conversation.find_by(id: conversation_id)
        unless convo
          return(
            OpenStruct.new(
              comments: [],
              errors: [error_response('conversation_id', 'could not be found.')]
            )
          )
        end

        if convo && !convo.user_ids.include?(current_user.id)
          return(
            OpenStruct.new(
              comments: [],
              errors: [
                error_response('user', 'cannot participate in the conversation')
              ]
            )
          )
        end

        comment =
          Comment.create(body: body, creator: current_user, conversation: convo)

        # escalates it to the messaging center & makes sure both users can see it
        convo.update(chat_enabled: true) if body.include?('@') || chat_enabled
        if convo.helpdesk &&
             convo.code.in?(
               [Conversation::GENERAL_CODE, Conversation::PRODUCT_CODE]
             )
          convo.update(code: Conversation::SUPPORT_CODE)
        end
      else
        convo =
          Conversation.create(
            chat_enabled: true,
            subject: subject || 'Hey...',
            helpdesk: helpdesk,
            code:
              helpdesk ? Conversation::SUPPORT_CODE : Conversation::GENERAL_CODE
          )
        (user_ids.map(&:to_i) + [current_user.id]).uniq.map do |participant_id|
          convo.user_conversations.create(user_id: participant_id)
        end
        comment =
          Comment.create(body: body, creator: current_user, conversation: convo)
      end

      if comment.persisted?
        comment.comment_read_receipts.create(
          user_id: current_user.id, read_at: Time.now.utc, comment: comment
        )

        convo.user_conversations.update_all(deleted_at: nil)
        helpdesk_auto_comment = nil

        if convo.helpdesk &&
             convo.code.in?(
               [Conversation::SUPPORT_CODE, Conversation::LOCKED_CODE]
             )
          if convo.subject.include?('Close our')
            begin
              SlackNotifier.send(
                "Account Close Request - https://jarvis.askzeta.com/support-session?id=#{
                  convo.id
                }",
                eng: ENV.fetch('SERVER_ENV', 'development') != 'production'
              )
            rescue Exception => e
              # let this always fall through - dont stop comment creation in case slack is down,
              # it times out, or anything.
            end
          else
            begin
              SlackNotifier.send(
                "New Message - https://jarvis.askzeta.com/support-session?id=#{
                  convo.id
                }",
                eng: ENV.fetch('SERVER_ENV', 'development') != 'production'
              )
            rescue Exception => e
              # let this always fall through - dont stop comment creation in case slack is down,
              # it times out, or anything.
            end
          end

          convo.reopen!
          convo.update(status: 'unread')
          creator = ::Admin.system_account

          if creator && !convo.received_helpdesk_autoresponse
            not_close_account =
              !convo.subject.downcase.include?(
                'close our zeta joint card account'
              )

            auto_msg =
              if not_close_account
                "Thanks for your message #{
                  current_user.first_name
                }! I'll get back to you within a business day or less. Meanwhile, you might find a quick answer in our frequently asked questions."
              else
                "We're sorry to see you go. I'll get back to you within a business day to get the process started."
              end
            should_skip_autoresponder =
              convo.comments.order(:created_at).first&.creator_type ==
                'Admin' && convo.created_at > 24.hours.ago
            unless should_skip_autoresponder
              send_faq = not_close_account
              helpdesk_auto_comment =
                Comment.create(
                  body: auto_msg,
                  creator: creator,
                  conversation: convo,
                  skip_notifications: true
                )
              if send_faq
                helpdesk_auto_comment_2 =
                  Comment.create(
                    body: 'See our FAQs',
                    creator: creator,
                    conversation: convo,
                    skip_notifications: true,
                    link_target: 'https://www.askzeta.com/help'
                  )
              end
              convo.update(received_helpdesk_autoresponse: Time.now.utc)
            end
          end
        end

        OpenStruct.new(
          comments: [
            comment,
            helpdesk_auto_comment,
            helpdesk_auto_comment_2
          ].compact,
          errors: []
        )
      else
        OpenStruct.new(comments: [comment], errors: model_errors(comment))
      end
    end
  end
end
