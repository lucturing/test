module Mutations
  module Admin
    class EditConversation < BaseMutation
      description 'Edit a conversation'

      argument :id, ID, required: true
      argument :assigned_admin_id, ID, required: false
      argument :resolved, Boolean, required: false
      argument :label, String, required: false
      argument :sublabel, String, required: false
      argument :product_raised, Boolean, required: false
      argument :status, String, required: false
      argument :subject, String, required: false
      argument :sam_status,
               String,
               required: false,
               description:
                 "Pass lock to lock out SAM, pass unlock to unlock SAM. Nil will not change SAM's status"

      field :conversation, Types::AdminConversationType, null: true
      field :errors, [Types::ErrorType], null: true

      def resolve(
        id:,
        assigned_admin_id: nil,
        resolved: nil,
        label: nil,
        sublabel: nil,
        product_raised: nil,
        status: nil,
        subject: nil,
        sam_status: nil
      )
        unless current_admin
          return(
            OpenStruct.new(
              conversation: nil,
              errors: [error_response('admin', 'must be signed in')]
            )
          )
        end

        conversation = Conversation.find_by(id: id)

        unless conversation
          return(
            OpenStruct.new(
              conversation: nil,
              errors: [error_response('id', 'could not be found')]
            )
          )
        end
        if assigned_admin_id
          unless ::Admin.exists?(id: assigned_admin_id)
            return(
              OpenStruct.new(
                conversation: nil,
                errors: [
                  error_response('assigned_admin_id', 'could not be found')
                ]
              )
            )
          end

          conversation.assigned_admin_id = assigned_admin_id
          if conversation.helpdesk_status == 'pending'
            conversation.helpdesk_status = 'assigned'
          end
        end
        if sam_status == 'lock'
          conversation.sam_disabled_at = Time.current
        elsif sam_status == 'unlock'
          conversation.sam_disabled_at = nil
        end

        conversation.subject = subject if subject.present?

        if resolved != nil
          if resolved && !conversation.resolved_at
            conversation.resolved_at = Time.current
            conversation.resolved_by_id = current_admin.id
            conversation.sam_disabled_at = Time.current
            conversation.helpdesk_status = 'resolved'
          elsif !resolved
            conversation.resolved_at = nil
            conversation.resolved_by_id = nil
            conversation.helpdesk_status = 'assigned'
            conversation.assigned_admin_id = current_admin.id
          end
        end

        if label.present? && conversation.label != label
          conversation.label = label
          conversation.sublabel = nil
        end

        conversation.sublabel = sublabel if sublabel.present?

        if product_raised != nil
          conversation.update(product_raised: product_raised)
        end

        if status.present?
          last_status_recorded_at =
            conversation.status_change_logs.maximum(:created_at) ||
              conversation.created_at

          previous_status = conversation.status

          StatusChangeLog.create(
            current_status: status,
            previous_status: previous_status,
            previous_status_duration:
              (Time.current - last_status_recorded_at).round,
            conversation_id: conversation.id
          )

          conversation.update(status: status)

          message =
            "#{current_admin.first_name} updated the conversation status"
          SystemLog.create(
            context: 'admin_action',
            event: 'admin_edit_conversation',
            message: message,
            source: conversation.users.first.main_account,
            data: {
              conversation_id: id,
              previous_status: previous_status,
              current_status: status
            }
          )
        end

        AdminLog.create(
          action: 'Mutations::Admin::EditConversation',
          params: {
            id: id,
            assigned_admin_id: assigned_admin_id,
            resolved: resolved,
            label: label,
            sublabel: sublabel
          },
          admin: current_admin,
          ip_address: context.dig(:log_params, :ip_address),
          browser: context.dig(:log_params, :browser),
          conversation_id: id
        )

        if conversation.save
          OpenStruct.new(conversation: conversation, errors: [])
        else
          OpenStruct.new(
            conversation: conversation,
            errors: model_errors(conversation)
          )
        end
      end
    end
  end
end
