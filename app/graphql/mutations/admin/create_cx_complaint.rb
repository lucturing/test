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
      argument :transaction_ids, [String], required: false
      argument :undisputed_transaction_ids, [String], required: false
      argument :paid_out_by_zeta_transaction_ids, [String], required: false
      argument :user_ids, [ID], required: true

      field :cx_complaint, Types::AdminCxComplaintType, null: true
      field :errors, [Types::ErrorType], null: true

      def resolve(
        conversation_id: nil,
        complaint_origin: 'customer',
        cx_lead: nil,
        date_of_complaint:,
        date_of_resolution: nil,
        description:,
        escalate_to_piermont: false,
        escalated_to_piermont_at: nil,
        raised_to_compliance: false,
        received_by: nil,
        reported_by: nil,
        reported_to_regulatory_authority: false,
        requester_id:,
        resolution: nil,
        status:,
        sub_tag: nil,
        tag:,
        transaction_ids: nil,
        undisputed_transaction_ids: nil,
        paid_out_by_zeta_transaction_ids: nil,
        user_ids:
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
            conversation_id: conversation_id,
            complaint_origin: complaint_origin,
            creator: current_admin,
            cx_lead: cx_lead,
            date_of_complaint: date_of_complaint,
            date_of_resolution: date_of_resolution,
            description: description,
            escalate_to_piermont: escalate_to_piermont,
            escalated_to_piermont_at: escalated_to_piermont_at,
            raised_to_compliance: raised_to_compliance,
            received_by: received_by,
            reported_by: reported_by,
            reported_to_regulatory_authority: reported_to_regulatory_authority,
            requester_id: requester_id,
            resolution: resolution,
            status: status,
            sub_tag: sub_tag,
            tag: tag
          )

        # Transaction relations:
        complaint.set_related_transactions(
          disputed_ids: transaction_ids || [],
          undisputed_ids: undisputed_transaction_ids || [],
          paid_out_by_zeta_ids: paid_out_by_zeta_transaction_ids || []
        )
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
          message: message,
          source: complaint,
          data: {
            user_ids: user_ids
          }
        )

        OpenStruct.new(cx_complaint: complaint, errors: [])
      end
    end
  end
end
