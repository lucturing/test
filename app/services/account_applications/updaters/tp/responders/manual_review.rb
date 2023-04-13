module AccountApplications
  module Updaters
    module Tp
      module Responders
        class ManualReview
          attr_reader :account_application, :data
          attr_accessor :account

          delegate :vault_client, to: :account_application

          def initialize(account_application:, data:)
            @account_application = account_application
            @data = data
          end

          def process
            return unless data.status == Treasury::Utils::MANUAL_REVIEW
            account_application.update(
              status: data.status,
              original_status: Treasury::Utils::MANUAL_REVIEW
            )
            unless account_application.manual_review_mailers_sent_at.present?
              account_application.person_applications.map do |pa|
                PersonApplications::KycJob.perform_later(id: pa.id)
              end
            end

            # if this is running "silently" from the user perspective, alert CX
            if account_application.skip_notifications? &&
                 !account_application.cx_notified_at
              Canary::Escalations::Email.notify(
                issue_type: 'account application manual review',
                severity: :low,
                to: 'brett@askzeta.com',
                message:
                  "An account application is in manual review for users #{account_application.users.map(&:email).to_sentence}"
              )

              account_application.update(cx_notified_at: Time.current)
            end
          end
        end
      end
    end
  end
end
