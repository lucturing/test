module Mutations
  module Admin
    class CreateCxComplaint < BaseMutation
      description 'Create a cx complaint'

      argument :cx_lead, String, required: false
      argument :conversation_id, ID, required: false
      argument :date_of_complaint,
               GraphQL::Types::ISO8601Date,
               required: true,
               description: 'The date of which the user reported the complaint'
      argument :description, String, required: true
      argument :resolution, String, required: false
      argument :requester_id, ID, required: true
      argument :status, String, required: true
      argument :tag, String, required: true
      argument :sub_tag, String, required: false
      argument :user_ids, [ID], required: true
      argument :raised_to_compliance, Boolean, required: false
      argument :transaction_ids, [String], required: false
      argument :undisputed_transaction_ids, [String], required: false
      argument :reported_to_regulatory_authority, Boolean, required: false
      argument :escalate_to_piermont, Boolean, required: false
      argument :date_of_resolution, GraphQL::Types::ISO8601Date, required: false
      argument :received_by, String, required: false

      field :cx_complaint, Types::AdminCxComplaintType, null: true
      field :errors, [Types::ErrorType], null: true

      def resolve(
        user_ids:,
        conversation_id: nil,
        date_of_complaint:,
        description:,
        requester_id:,
        resolution: nil,
        raised_to_compliance: false,
        tag:,
        sub_tag: nil,
        status:,
        cx_lead: nil,
        transaction_ids: nil,
        undisputed_transaction_ids: nil,
        reported_to_regulatory_authority: false,
        escalate_to_piermont: false,
        date_of_resolution: nil,
        received_by: nil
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
          CxComplaint.create(
            creator: current_admin,
            conversation_id: conversation_id,
            date_of_complaint: date_of_complaint,
            description: description,
            resolution: resolution,
            requester_id: requester_id,
            raised_to_compliance: raised_to_compliance,
            tag: tag,
            sub_tag: sub_tag,
            status: status,
            cx_lead: cx_lead,
            undisputed_trans: Tran.where(id: undisputed_transaction_ids),
            trans: Tran.where(id: transaction_ids),
            reported_to_regulatory_authority: reported_to_regulatory_authority,
            escalate_to_piermont: escalate_to_piermont,
            date_of_resolution: date_of_resolution,
            received_by: received_by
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
