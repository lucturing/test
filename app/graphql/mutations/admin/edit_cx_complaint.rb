module Mutations
  module Admin
    class EditCxComplaint < BaseMutation
      description 'Edit an existing cx complaint'

      argument :id, ID, required: true
      argument :complaint_origin, String, required: false
      argument :description, String, required: false
      argument :resolution, String, required: false
      argument :status, String, required: false
      argument :tag, String, required: false
      argument :sub_tag, String, required: false
      argument :cx_lead, String, required: false
      argument :raised_to_compliance, Boolean, required: false
      argument :transaction_ids, [String], required: false
      argument :undisputed_transaction_ids, [String], required: false
      argument :paid_out_by_zeta_transaction_ids, [String], required: false
      argument :reported_to_regulatory_authority, Boolean, required: false
      argument :escalate_to_piermont, Boolean, required: false
      argument :escalated_to_piermont_at,
               GraphQL::Types::ISO8601DateTime,
               required: false
      argument :date_of_resolution, GraphQL::Types::ISO8601Date, required: false
      argument :received_by, String, required: false
      argument :reported_by, String, required: false

      field :cx_complaint, Types::AdminCxComplaintType, null: true
      field :errors, [Types::ErrorType], null: true

      def resolve(
        id:,
        complaint_origin: nil,
        description: nil,
        resolution: nil,
        status: nil,
        tag: nil,
        sub_tag: nil,
        cx_lead: nil,
        raised_to_compliance: nil,
        transaction_ids: nil,
        undisputed_transaction_ids: nil,
        paid_out_by_zeta_transaction_ids: nil,
        reported_to_regulatory_authority: false,
        escalate_to_piermont: false,
        escalated_to_piermont_at: nil,
        date_of_resolution: nil,
        received_by: nil,
        reported_by: nil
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

        to_update[:complaint_origin] = complaint_origin if complaint_origin
          .present?
        to_update[:description] = description if description.present?
        to_update[:resolution] = resolution if resolution.present?
        to_update[:status] = status if status.present?
        to_update[:tag] = tag if tag.present?
        to_update[:sub_tag] = sub_tag if sub_tag.present?
        to_update[:cx_lead] = cx_lead if cx_lead.present?
        if raised_to_compliance.present?
          to_update[:raised_to_compliance] = raised_to_compliance
        end

        to_update[:reported_to_regulatory_authority] =
          reported_to_regulatory_authority
        to_update[:escalate_to_piermont] =
          escalate_to_piermont if escalate_to_piermont.present?
        to_update[:escalated_to_piermont_at] =
          escalated_to_piermont_at if escalated_to_piermont_at.present?
        to_update[:date_of_resolution] =
          date_of_resolution if date_of_resolution.present?
        to_update[:received_by] = received_by if received_by.present?
        to_update[:reported_by] = reported_by if reported_by.present?

        # Transaction relations:
        if transaction_ids.present? || undisputed_transaction_ids.present? ||
             paid_out_by_zeta_transaction_ids.present?
          complaint.set_related_transactions(
            disputed_ids: transaction_ids || [],
            undisputed_ids: undisputed_transaction_ids || [],
            paid_out_by_zeta_ids: paid_out_by_zeta_transaction_ids || []
          )
        end
        complaint.update(to_update) if to_update.keys.size > 0

        message = "#{current_admin.first_name} edited a complaint"
        SystemLog.create(
          context: 'admin_action',
          event: 'admin_edit_cx_complaint',
          message: message,
          source: complaint,
          data: {
            id: complaint.id
          }
        )

        OpenStruct.new(cx_complaint: complaint, errors: [])
      end
    end
  end
end
