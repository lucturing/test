module AccountApplications
  module Updaters
    module Tp
      module Responders
        module Companion
          class Approved
            attr_reader :account_application, :data, :account

            delegate :vault_client, to: :account_application

            def initialize(account_application:, data:)
              @account_application = account_application
              @account = account_application&.result_account
              @data = data
            end

            def companion
              # companion applications only have one user
              account_application.person_applications.first.user
            end

            def process
              return unless data.account_id && account && companion

              unless account_application.original_status
                account_application.update(
                  original_status: Treasury::Utils::APPROVED_STATUS
                )
              end

              # Enroll in OFAC monitoring
              PersonApplications::OfacEnrollmentJob.perform_later(
                person_application_id:
                  account_application.person_applications.first.id
              )

              # this will retry if the data isnt available yet.
              Companions::AuthorizedUserSync
                .new(companion:)
                .process

              account_application.update(
                status: Treasury::Utils::APPROVED_STATUS,
                final_decisioned_at: Time.current
              )

              account.owners.each do |owner|
                existing_event =
                  ActivityEvent
                  .where(
                    user: owner,
                    event: Activity::Companions::Added::EVENT
                  )
                  .select { |e| e.meta['companion_id'] == companion.id }
                  .first

                next if existing_event.present?

                ActivityEvent.create(
                  user: owner,
                  event: Activity::Companions::Added::EVENT,
                  meta: {
                    account_id: account.id,
                    companion_id: companion.id
                  }
                )
              end

              if account_application.original_status == Treasury::Utils::MANUAL_REVIEW
                Companions::EnsurePhysicalCardIssuedJob.perform_later(companion_id: companion.id)
              end
            end
          end
        end
      end
    end
  end
end
