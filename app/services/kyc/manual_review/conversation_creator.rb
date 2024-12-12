module Kyc
  module ManualReview
    class ConversationCreator
      CATEGORY = 'Manual Review'.freeze
      SUBJECT = 'COMPLETE YOUR APPLICATION'.freeze

      attr_reader :doc_req, :convo_exists, :errors

      def initialize(doc_req:)
        @doc_req = doc_req
        @errors = []
        @convo_exists = Conversation.exists?(source: doc_req)
      end

      def process
        if convo_exists
          errors << {
            conversation_id: 'Conversation already exists'
          }
          SystemLog.create(
            context: 'info',
            event: 'doc_req_convo_exists',
            message: 'Not creating new conversation for DocumentationRequest',
            data: {
              doc_req_id: doc_req.id,
              existing_convo_id: conversation.id
            }
          )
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
          source: doc_req
        ).tap do |convo|
          if convo.new_record?
            convo.update(
              subject: SUBJECT,
              status: 'unread',
              users: [doc_req.user],
              code: ::Conversation::SUPPORT_CODE,
              helpdesk: true
            )
            category = ConversationCategory.find_by(name: CATEGORY)
            conversation.conversation_categories << category
          end
        end
      end

      def comment_body
        @comment_body = if doc_req.source.account_applications.not_archived.first.companion?
                          <<~COMMENT
                            Before we can review your companion application, it looks like we need a little more documentation.

                            #{doc_req.markdown_docs}

                            Feel free to reply to this message if you need any help.
                          COMMENT
                        else

                          <<~COMMENT
                            Before we can open your Zeta #{
                              doc_req.source.account_applications.not_archived.first.account_type.capitalize
                            } Account, it looks like we need a little more documentation.

                            #{doc_req.markdown_docs}

                            Feel free to reply to this message if you need any help.
                          COMMENT
                        end
      end
    end
  end
end
