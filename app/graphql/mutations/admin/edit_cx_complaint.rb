module Mutations
  module Admin
    class EditCxComplaint < BaseMutation
      description 'Edit an existing cx complaint'

      argument :id, ID, required: true
      argument :description, String, required: false
      argument :resolution, String, required: false
      argument :status, String, required: false
      argument :tag, String, required: false
      argument :sub_tag, String, required: false
      argument :cx_lead, String, required: false
      argument :raised_to_compliance, Boolean, required: false
      argument :transaction_ids, [String], required: false

      field :cx_complaint, Types::AdminCxComplaintType, null: true
      field :errors, [Types::ErrorType], null: true

      def resolve(
        id:,
        description: nil,
        resolution: nil,
        status: nil,
        tag: nil,
        sub_tag: nil,
        cx_lead: nil,
        raised_to_compliance: nil,
        transaction_ids: nil
      )
        unless current_admin
          return(
            OpenStruct.new(
              cx_complaint: nil,
              errors: [error_response('admin', 'must be signed in')]
            )
          )
        end

        complaint = CxComplaint.find_by(id: id)

        unless complaint
          return(
            OpenStruct.new(
              cx_complaint: nil,
              errors: [error_response('complaint', 'could not be found')]
            )
          )
        end

        to_update = {}

        to_update[:description] = description if description.present?
        to_update[:resolution] = resolution if resolution.present?
        to_update[:status] = status if status.present?
        to_update[:tag] = tag if tag.present?
        to_update[:sub_tag] = sub_tag if sub_tag.present?
        to_update[:cx_lead] = cx_lead if cx_lead.present?
        if raised_to_compliance.present?
          to_update[:raised_to_compliance] = raised_to_compliance
        end

        if transaction_ids.present?
          to_update[:trans] = Tran.where(id: transaction_ids)
        end

        complaint.update(to_update) if to_update.keys.size > 0

        message = "#{current_admin.first_name} edited a complaint"
        SystemLog.create(
          context: 'admin_action',
          event: 'admin_edit_cx_complaint',
          message: message,
          object: complaint,
          data: {
            id: complaint.id
          }
        )

        OpenStruct.new(cx_complaint: complaint, errors: [])
      end
    end
  end
end
