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

        new_person_apps =
          aa.person_applications.map do |pa|
            unless pa.kyc_status == PersonApplication::APPROVED_STATUS
              pa.invalidate
            end
            creator =
              PersonApplications::Creator.new(
                user: pa.user,
                bank_client: pa.bank_client,
                kyc_model: pa.kyc_model
              )

            creator.process
            return nil unless creator.person_application.external_id
            creator.person_application
          end

        if new_person_apps.include?(nil)
          return(
            resubmittal_failure(
              error: 'new_app',
              message: 'could not be created'
            )
          )
        end

        aa.archive(by: current_admin)

        app_submitter =
          AccountApplications::Creators::Standard.new(
            person_applications: new_person_apps,
            skip_notifications: true,
            override_ikey: true,
            team_id: aa.team_id,
            account_type: aa.account_type
          )

        app_submitter.process

        if app_submitter.account_application.in_progress?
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
