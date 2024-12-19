module Kyc
  module ManualReview
    class ConversationCreator
      CATEGORY = 'Manual Review'.freeze
      SUBJECT = 'COMPLETE YOUR APPLICATION'.freeze
      COMPANION_SUBJECT = 'COMPLETE COMPANION APPLICATION'.freeze

      attr_reader :person_application, :doc_req, :convo_exists, :errors

      def initialize(person_application:)
        @person_application = person_application
        @doc_req = person_application.documentation_request
        @errors = []
        @convo_exists = Conversation.exists?(source: person_application)
      end

      def process
        if convo_exists
          errors << {
            conversation_id: 'Conversation already exists'
          }
          false
        else
          ::Comment.create!(
            body: comment_body,
            creator: Admin.system_account,
            conversation:
          )
        end
      end

      def conversation
        @conversation ||= ::Conversation.find_or_initialize_by(
          source: person_application
        ).tap do |convo|
          if convo.new_record?
            users = if person_application.user.is_a?(User)
                      [person_application.user]
                    elsif person_application.user.is_a?(Companion)
                      account_app.result_account.owners
                    end

            convo.update(
              subject: account_app.companion? ? COMPANION_SUBJECT : SUBJECT,
              status: 'unread',
              users:,
              code: ::Conversation::SUPPORT_CODE,
              helpdesk: true
            )
            category = ConversationCategory.find_by(name: CATEGORY)
            conversation.conversation_categories << category
          end
        end
      end

      def account_app
        @account_app ||= person_application.account_applications.not_archived.first
      end

      def comment_body
        return @comment_body if @comment_body

        if doc_req
          @comment_body = if account_app.companion?
                            <<~COMMENT
                              Before we can review your companion application, it looks like we need a little more documentation.

                              #{doc_req.markdown_docs}

                              Feel free to reply to this message if you need any help.
                            COMMENT
                          else

                            <<~COMMENT
                              Before we can open your Zeta #{
                                account_app.account_type.capitalize
                              } Account, it looks like we need a little more documentation.

                              #{doc_req.markdown_docs}

                              Feel free to reply to this message if you need any help.
                            COMMENT
                          end
        else
          review_pas = account_app.person_applications.manual_review

          @comment_body = <<~COMMENT
            Hi #{person_application.user.first_name}, it looks like we need a little more documentation from #{review_pas.present? ? review_pas.map { |pa| pa.user.first_name }.join(' and ') : 'your partner'} before we can process your application for a Zeta Account.

            If you have any questions or need help, we're here for you!
          COMMENT
        end
      end
    end
  end
end
