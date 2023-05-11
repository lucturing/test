module Mutations
  class CreateComment < BaseMutation
    description 'Creates a comment and its conversation'

    field :comments, [Types::CommentType], null: true
    field :errors, [Types::ErrorType], null: true

    argument :source_id,
             ID,
             required: false,
             description:
               'Should be present with sourceType when leaving a comment outside of an existing conversation'
    argument :source_type,
             String,
             required: false,
             description:
               'Should be present with sourceId when leaving a comment outside of an existing conversation'
    argument :body,
             String,
             required: true,
             description: 'The comment that should be saved.'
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
    argument :link_target,
             String,
             required: false,
             description: 'URL for an optional link appended to this comment'
    argument :link_message,
             String,
             required: false,
             description: 'Copy for an optional link appended to this comment'
    argument :asset,
             Types::Input::AssetInputType,
             required: false,
             description: 'An image to attach to this comment'
    argument :team_id,
             ID,
             required: false,
             description:
               'The ID of the team this user is creating a conversation for'

    def resolve(
      source_id: nil,
      source_type: nil,
      body:,
      conversation_id: nil,
      helpdesk: false,
      user_ids: [],
      chat_enabled: nil,
      subject: nil,
      link_target: nil,
      link_message: nil,
      asset: OpenStruct.new,
      team_id: nil
    )
      @body = body
      @link_target = link_target
      @link_message = link_message
      @asset = asset

      return respond_with_error('user', 'must be signed in') unless current_user

      unless link_params_both_present_or_absent
        return(
          respond_with_error(
            link_target.blank? ? 'link_target' : 'link_message',
            'cannot be blank when creating a link'
          )
        )
      end

      if source_type.present? && source_id.present?
        source = source_type.constantize.find_by(id: source_id)
        unless source
          return(
            respond_with_error(
              'source_id',
              "could not be found for #{source_type}"
            )
          )
        end

        unless source.respond_to?(:can_be_commented_on_by?) &&
                 source.can_be_commented_on_by?(current_user)
          return(
            respond_with_error('source_type', 'is not eligible for comments')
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
            respond_with_error('user', 'cannot participate in the conversation')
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
              team_id: team_id,
              users: [current_user, *User.where(id: user_ids)].uniq,
              code:
                if helpdesk
                  Conversation::SUPPORT_CODE
                else
                  Conversation::GENERAL_CODE
                end
            )
          if !convo.valid?
            return(
              respond_with_error(
                convo.errors.first.attribute,
                convo.errors.first.message
              )
            )
          end
        elsif convo
          # escalates it to the messaging center & makes sure both users can see it
          convo.update(chat_enabled: true) if body.include?('@') || chat_enabled
          if team_id.present? && convo.team_id != team_id
            convo.update(team_id: team_id)

            if !convo.valid?
              return(
                respond_with_error(
                  convo.errors.first.attribute,
                  convo.errors.first.message
                )
              )
            end
          end
        end

        create_comments(convo)
      elsif conversation_id.present?
        convo = Conversation.find_by(id: conversation_id)
        unless convo
          return respond_with_error('conversation_id', 'could not be found.')
        end

        if convo && !convo.user_ids.include?(current_user.id)
          return(
            respond_with_error('user', 'cannot participate in the conversation')
          )
        end

        if team_id.present? && convo.team_id != team_id
          convo.update(team_id: team_id)

          if !convo.valid?
            return(
              respond_with_error(
                convo.errors.first.attribute,
                convo.errors.first.message
              )
            )
          end
        end
        create_comments(convo)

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
            team_id: team_id,
            users: [current_user, *User.where(id: user_ids)].uniq,
            code:
              helpdesk ? Conversation::SUPPORT_CODE : Conversation::GENERAL_CODE
          )

        if !convo.valid?
          return(
            respond_with_error(
              convo.errors.first.attribute,
              convo.errors.first.message
            )
          )
        end
        create_comments(convo)
      end

      if comment.persisted?
        comment.comment_read_receipts.create(
          user_id: current_user.id,
          read_at: Time.now.utc,
          comment: comment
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
              # disabled
              # SlackNotifier.send(
              #   "New Message - https://jarvis.askzeta.com/support-session?id=#{
              #     convo.id
              #   }",
              #   eng: ENV.fetch('SERVER_ENV', 'development') != 'production'
              # )
            rescue Exception => e
              # let this always fall through - dont stop comment creation in case slack is down,
              # it times out, or anything.
            end
          end

          convo.reopen!
          convo.update(status: 'unread')
          creator = ::Admin.system_account

          if creator && !convo.received_helpdesk_autoresponse
            legal_name_change = convo.subject.match? /legal name change/i
            close_account = convo.subject.match? /^close .+ account$/i

            auto_msg =
              if legal_name_change
                <<~MSG
                Hi #{current_user.first_name}, for your security, we’ll need more information to change your legal name. **Please send us a photo of one of the following docs:**
                * Marriage certificate
                * Divorce papers
                * Court-issued name change document
                * Valid government ID
                MSG
              elsif close_account
                <<~MSG
                We're sorry to see you go. Be on the lookout here for next steps from us to help you close the account. Your concierge will reach out to assist within 1 business day.
                \nIn the meantime, here are some tips and suggestions to help make the account closure process go smoothly:
                    \n- To close the account, the balance must be at $0. If there are any funds still in the account, please transfer them out. 
                    We will not be able to close the account until the balance has been brought to $0.
                    \n- Please let us know about your experience with us and why you’ve decided to close your account. 
                If there’s anything we can do to help you achieve your financial goals, we are all ears! We love receiving feedback - many of the features you have seen on your Zeta account came directly from our users.
                \nAgain, please keep the app installed and be on the look out for additional follow up from your Concierge here with next steps to close the account. Thanks! :)
                MSG
              else
                "Thanks for your message #{
                  current_user.first_name
                }! I'll get back to you within a business day or less. Meanwhile, you might find a quick answer in our frequently asked questions."
              end
            last_admin_comment =
              convo
                .comments
                .where(creator_type: 'Admin')
                .order(:created_at)
                .last
            should_skip_autoresponder =
              last_admin_comment && last_admin_comment.created_at > 12.hours.ago

            unless should_skip_autoresponder
              send_faq = !close_account && !legal_name_change
              helpdesk_auto_comment =
                Comment.create(
                  body: auto_msg,
                  creator: creator,
                  conversation: convo,
                  skip_notifications: true,
                  skip_subscription_update: true
                )
              if send_faq
                helpdesk_auto_comment_2 =
                  Comment.create(
                    body: 'See our FAQs',
                    creator: creator,
                    conversation: convo,
                    skip_notifications: true,
                    link_target: 'https://www.askzeta.com/help',
                    skip_subscription_update: true
                  )
              end
              convo.update(received_helpdesk_autoresponse: Time.now.utc)
            end
          end
        end

        comments = [
          comment,
          link_comment,
          helpdesk_auto_comment,
          helpdesk_auto_comment_2
        ].compact

        # ONLY trigger subscription update for 1 of the multiple comments potentially created
        convo.user_ids.map do |user_id|
          PusherClient.new.trigger(
            channel: "private-conversations-#{user_id}",
            message: 'comment created'
          )
          Notifications::Event.instrument(
            Notifications::Event::COMMENT_CREATED,
            id: comments.first.id,
            user_id: user_id
          )
        end

        OpenStruct.new(comments: comments, errors: [])
      else
        OpenStruct.new(comments: [comment], errors: model_errors(comment))
      end
    end

    private

    attr_reader :comment, :comments, :body, :link_target, :link_message, :asset

    def comment
      @comment = comments.first
    end

    def link_comment
      @link_comment = comments.second
    end

    def create_comments(conversation)
      @comments =
        conversation.comments.create(
          [
            {
              body: body,
              creator: current_user,
              skip_subscription_update: true,
              asset_key: asset&.key,
              asset_type: asset&.type
            },
            link_comment_params
          ].compact
        )
    end

    def link_comment_params
      return if link_target.blank? || link_message.blank?

      {
        body: link_message,
        link_target: link_target,
        creator: current_user,
        skip_notifications: true
      }
    end

    def link_params_both_present_or_absent
      link_target.blank? == link_message.blank?
    end

    def respond_with_error(field, message)
      OpenStruct.new(comments: [], errors: [error_response(field, message)])
    end
  end
end
