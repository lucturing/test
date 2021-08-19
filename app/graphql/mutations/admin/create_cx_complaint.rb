module Mutations
  module Admin
    class CreateCxComplaint < BaseMutation
      description 'Create a cx complaint'

      argument :creator_id, ID, required: true
      argument :cx_lead, String, required: false
      argument :conversation_id, ID, required: false
      argument :creator_type, String, required: true
      argument :date_of_complaint, GraphQL::Types::ISO8601Date, required: true
      argument :description, String, required: true
      argument :resolution, String, required: false
      argument :requester_id, ID, required: true
      argument :status, String, required: true
      argument :tag, String, required: true
      argument :sub_tag, String, required: true
      argument :user_ids, [ID], required: true
      argument :raised_to_compliance, Boolean, required: false

      field :cx_complaint, Types::AdminCxComplaintType, null: true
      field :errors, [Types::ErrorType], null: true

      def resolve(
        user_ids:,
        conversation_id: nil,
        creator_id:,
        creator_type:,
        date_of_complaint:,
        description:,
        requester_id:,
        resolution: nil,
        raised_to_compliance: nil,
        tag:,
        sub_tag:,
        status:,
        cx_lead: nil
      )
        unless current_admin
          return(
            OpenStruct.new(
              cx_complaint: nil,
              errors: [error_response('admin', 'must be signed in')]
            )
          )
        end

        users = user_ids.map { |id| User.find_by(id: id) }

        if users.include?(nil)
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
            creator_id: creator_id,
            creator_type: creator_type,
            conversation_id: conversation_id,
            date_of_complaint: date_of_complaint,
            description: description,
            resolution: resolution,
            requester_id: requester_id,
            raised_to_compliance: raised_to_compliance,
            tag: tag,
            sub_tag: sub_tag,
            status: status,
            cx_lead: cx_lead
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

        OpenStruct.new(cx_complaint: complaint, errors: [])
      end
    end
  end
end
