module Mutations
  module Admin
    class CreateCxComplaint < BaseMutation
      description 'Create a cx complaint'

      argument :conversation_id, ID, required: false
      argument :complaint_origin, String, required: false
      argument :cx_lead, String, required: false
      argument :date_of_complaint,
               GraphQL::Types::ISO8601Date,
               required: true,
               description: 'The date of which the user reported the complaint'
      argument :date_of_resolution, GraphQL::Types::ISO8601Date, required: false
      argument :description, String, required: true
      argument :escalate_to_piermont, Boolean, required: false
      argument :escalated_to_piermont_at,
               GraphQL::Types::ISO8601DateTime,
               required: false
      argument :raised_to_compliance, Boolean, required: false
      argument :received_by, String, required: false
      argument :reported_by, String, required: false
      argument :reported_to_regulatory_authority, Boolean, required: false
      argument :requester_id, ID, required: true
      argument :resolution, String, required: false
      argument :status, String, required: true
      argument :sub_tag, String, required: false
      argument :tag, String, required: true
      # DEPRECATED
      argument :transaction_ids, [String], required: false
      argument :undisputed_transaction_ids, [String], required: false
      argument :paid_out_by_zeta_transaction_ids, [String], required: false
      # NEW
      argument :disputed_transactions,
               [Types::Input::CxComplaintTranInputType],
               required: false
      argument :undisputed_transactions,
               [Types::Input::CxComplaintTranInputType],
               required: false
      argument :paid_out_by_zeta_transactions,
               [Types::Input::CxComplaintTranInputType],
               required: false

      argument :user_ids, [ID], required: true

      field :cx_complaint, Types::AdminCxComplaintType, null: true
      field :errors, [Types::ErrorType], null: true

      def resolve(
        date_of_complaint:, description:, requester_id:, status:, tag:, user_ids:, conversation_id: nil,
        complaint_origin: 'customer',
        cx_lead: nil,
        date_of_resolution: nil,
        escalate_to_piermont: false,
        escalated_to_piermont_at: nil,
        raised_to_compliance: false,
        received_by: nil,
        reported_by: nil,
        reported_to_regulatory_authority: false,
        resolution: nil,
        sub_tag: nil,
        transaction_ids: nil,
        undisputed_transaction_ids: nil,
        paid_out_by_zeta_transaction_ids: nil,
        disputed_transactions: nil,
        undisputed_transactions: nil,
        paid_out_by_zeta_transactions: nil
      )
        unless current_admin
          return(
            OpenStruct.new(
              cx_complaint: nil,
              errors: [error_response('admin', 'must be signed in')]
            )
          )
        end

        users = User.where(id: user_ids)

        unless users.present?
          return(
            OpenStruct.new(
              cx_complaint: nil,
              errors: [error_response('users', 'could not be found')]
            )
          )
        end

        if conversation_id.present?
          conversation = Conversation.find_by(id: conversation_id)
          if conversation_id && !conversation
            return(
              OpenStruct.new(
                cx_complaint: nil,
                errors: [error_response('conversation', 'could not be found')]
              )
            )
          end
        end

        complaint =
          CxComplaint.new(
            conversation_id:,
            complaint_origin:,
            creator: current_admin,
            cx_lead:,
            date_of_complaint:,
            date_of_resolution:,
            description:,
            escalate_to_piermont:,
            escalated_to_piermont_at:,
            raised_to_compliance:,
            received_by:,
            reported_by:,
            reported_to_regulatory_authority:,
            requester_id:,
            resolution:,
            status:,
            sub_tag:,
            tag:
          )

        # Transaction relations:
        if transaction_ids.present? || undisputed_transaction_ids.present? ||
           paid_out_by_zeta_transaction_ids.present?
          complaint.set_related_transactions(
            disputed_ids: transaction_ids || [],
            undisputed_ids: undisputed_transaction_ids || [],
            paid_out_by_zeta_ids: paid_out_by_zeta_transaction_ids || []
          )
        end
        # New transaction relations:
        if disputed_transactions.present? || undisputed_transactions.present? ||
           paid_out_by_zeta_transactions.present?
          complaint.set_related_transactions(
            disputed_tx_info: disputed_transactions || [],
            undisputed_tx_info: undisputed_transactions || [],
            paid_out_by_zeta_tx_info: paid_out_by_zeta_transactions || []
          )
        end
        unless complaint
          return(
            OpenStruct.new(
              cx_complaint: nil,
              errors: [error_response('complaint', 'could not be created')]
            )
          )
        end

        if complaint.save!
          users.map do |user|
            complaint.user_complaints.create(
              user_id: user.id,
              cx_complaint_id: complaint.id
            )
          end
        else
          return(
            OpenStruct.new(
              cx_complaint: nil,
              errors: [error_response('complaint', 'could not be created')]
            )
          )
        end

        message = "#{current_admin.first_name} filed a complaint"
        SystemLog.create(
          context: 'admin_action',
          event: 'admin_create_cx_complaint',
          message:,
          source: complaint,
          data: {
            user_ids:
          }
        )

        OpenStruct.new(cx_complaint: complaint, errors: [])
      end
    end
  end
end
