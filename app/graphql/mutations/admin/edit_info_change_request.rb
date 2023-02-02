module Mutations
  module Admin
    class EditInfoChangeRequest < BaseMutation
      graphql_name 'AdminEditInfoChangeRequest'
      description 'Edit a users address change request'

      argument :id, ID, required: true

      argument :street_address_1, String, required: false
      argument :street_address_2, String, required: false
      argument :city, String, required: false
      argument :state, String, required: false
      argument :zipcode, String, required: false

      argument :mailing_street_address_1, String, required: false
      argument :mailing_street_address_2, String, required: false
      argument :mailing_city, String, required: false
      argument :mailing_state, String, required: false
      argument :mailing_zipcode, String, required: false

      argument :apply_to, [String], required: false
      argument :status, String, required: false
      argument :conversation_subject, String, required: false
      argument :conversation_body, String, required: false

      field :info_change_request, Types::AdminInfoChangeRequestType, null: true
      field :errors, [Types::ErrorType], null: true

      def resolve(
        id:,
        city: nil,
        state: nil,
        street_address_1: nil,
        street_address_2: nil,
        zipcode: nil,
        mailing_city: nil,
        mailing_state: nil,
        mailing_street_address_1: nil,
        mailing_street_address_2: nil,
        mailing_zipcode: nil,
        conversation_subject: nil,
        conversation_body: nil,
        apply_to: nil,
        status: nil
      )
        unless current_admin.present?
          return(
            OpenStruct.new(
              info_change_request: nil,
              errors: [error_response('admin', 'must be signed in')]
            )
          )
        end

        change_request = ::InfoChangeRequest.find_by(id: id)
        unless change_request.present?
          return(
            OpenStruct.new(
              info_change_request: nil,
              errors: [
                error_response(
                  'id',
                  'Could not locate this information change request. Please create a new one.'
                )
              ]
            )
          )
        end

        if conversation_body.present? && conversation_subject.present?
          if change_request.conversation.present?
            return(
              OpenStruct.new(
                info_change_request: nil,
                errors: [
                  error_response(
                    'id',
                    'Conversation already exists for this change request'
                  )
                ]
              )
            )
          else
            conversation =
              change_request.create_conversation(
                chat_enabled: true,
                subject: conversation_subject,
                helpdesk: true,
                code: Conversation::SUPPORT_CODE,
                assigned_admin_id: current_admin.id,
                users: [change_request.user]
              )

            conversation.comments.create(
              creator: current_admin,
              body: conversation_body
            )
          end
        end

        unless change_request.incomplete?
          return(
            OpenStruct.new(
              info_change_request: nil,
              errors: [
                error_response(
                  'id',
                  'This change request is completed and cannot be changed. Please make changes directly on the users profile'
                )
              ]
            )
          )
        end

        # We aren't making changes here, just using existing validations
        profile_updater =
          ::Users::ProfileUpdater.new(
            user: change_request.user,
            params: {
              city: city,
              state: state,
              street_address_1: street_address_1,
              street_address_2: street_address_2,
              zipcode: zipcode,
              mailing_city: mailing_city,
              mailing_state: mailing_state,
              mailing_street_address_1: mailing_street_address_1,
              mailing_street_address_2: mailing_street_address_2,
              mailing_zipcode: mailing_zipcode,
              skip_address_verify: true
            }
          )

        unless profile_updater.valid_params?
          return(
            OpenStruct.new(
              info_change_request: nil,
              errors:
                profile_updater.errors.map do |e|
                  error_response(e.keys.first, e.values.first)
                end
            )
          )
        end

        if status.present?
          case status
          when ::InfoChangeRequest.statuses[:approved]
            applier =
              ::ChangeRequests::Applier.new(
                request: change_request,
                approved_by: current_admin
              )

            unless applier.process
              return(
                OpenStruct.new(
                  info_change_request: nil,
                  errors: [
                    error_response(
                      'id',
                      "Sorry, we're having trouble updating this change request. Please try again."
                    )
                  ]
                )
              )
            end
          else
            unless change_request.update(status: status)
              return(
                OpenStruct.new(
                  info_change_request: nil,
                  errors: [
                    error_response(
                      'id',
                      "Sorry, we're having trouble updating this change request. Please try again."
                    )
                  ]
                )
              )
            end
          end
        end

        if change_request.update(
             {
               city: city&.strip&.presence,
               state: state&.strip&.presence,
               street_address_1: street_address_1&.strip&.presence,
               street_address_2: street_address_2&.strip&.presence,
               zipcode: zipcode&.strip&.presence,
               mailing_city: mailing_city&.strip&.presence,
               mailing_state: mailing_state&.strip&.presence,
               mailing_street_address_1:
                 mailing_street_address_1&.strip&.presence,
               mailing_street_address_2:
                 mailing_street_address_2&.strip&.presence,
               mailing_zipcode: mailing_zipcode&.strip&.presence,
               apply_to: apply_to&.presence
             }.compact
           )
          OpenStruct.new(info_change_request: change_request.reload, errors: [])
        else
          OpenStruct.new(
            info_change_request: nil,
            errors: [
              error_response(
                'id',
                "Sorry, we're having trouble updating this change request. Please try again."
              )
            ]
          )
        end
      end
    end
  end
end
