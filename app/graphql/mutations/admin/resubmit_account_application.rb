module Mutations
  module Admin
    class ResubmitAccountApplication < BaseMutation
      description 'Recreates a person application for the queried user, submits person applications for both users before resubmitting account application'

      argument :id, ID, required: true

      field :account_application, Types::AccountApplicationType, null: true
      field :errors, [Types::ErrorType], null: true

      def resolve(id:)
        unless current_admin
          return(
            resubmittal_failure(error: 'admin', message: 'must be signed in')
          )
        end

        aa = AccountApplication.find_by(id: id)

        unless aa&.status != 'approved' && aa&.account.nil?
          return(
            resubmittal_failure(
              error: 'previous_application',
              message: 'has status approved'
            )
          )
        end

        unless aa
          return(
            resubmittal_failure(
              error: 'previous_account_application',
              message: 'could not be found'
            )
          )
        end

        new_user_app =
          aa.users.first.person_applications.create(bank_client: aa.bank_client)
        pas =
          PersonApplications::Submitter.new(person_application: new_user_app)

        pas.process

        unless new_user_app.reload.external_id
          return(
            resubmittal_failure(
              error: 'new_user_app',
              message: 'could not be created'
            )
          )
        end

        new_partner_app =
          aa.users.last.person_applications.create(bank_client: aa.bank_client)
        PersonApplications::Submitter.new(person_application: new_partner_app)
          .process

        unless new_partner_app.reload.external_id
          return(
            resubmittal_failure(
              error: 'new_partner_app',
              message: 'could not be created'
            )
          )
        end

        # an account application can only be resubmitted 1 time - this stops 2 admins trying,
        # and stops an error that causes client retries. Its important b/c the AA::Submitter
        # is going to override the ikey so TP doesnt ignore us, so we need to keep it idempotent
        ikey_slug = "admin_resubmit_account_application-#{aa.id}"
        ikey =
          begin
            IdempotencyKey.create(key: ikey_slug, location: self.class.name)
          rescue ActiveRecord::RecordNotUnique
            return(
              resubmittal_failure(
                error: 'new_account_application',
                message: 'could not be processed '
              )
            )
          end

        aa.archive(by: current_admin)

        app_submitter =
          AccountApplications::Submitter.new(
            user_application: new_user_app,
            partner_application: new_partner_app,
            skip_notifications: true,
            override_ikey: true,
            team_id: aa.team_id
          )

        app_submitter.process

        if app_submitter.account_application.tp_id.present?
          OpenStruct.new(
            account_application: app_submitter.account_application,
            errors: []
          )
        else
          resubmittal_failure(
            error: 'new_account_application',
            message: 'could not be processed '
          )
        end
      end

      def resubmittal_failure(error:, message:)
        OpenStruct.new(
          account_application: nil,
          errors: [error_response(error, message)]
        )
      end
    end
  end
end
