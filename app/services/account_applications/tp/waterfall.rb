module AccountApplications
  module Tp
    class Waterfall
      attr_reader :account_application, :errors, :response

      delegate :person_applications, to: :account_application

      def initialize(account_application:)
        @account_application = account_application
        @errors = []
      end

      def process
        run_kyc
        complete
      end

      def run_kyc
        i = 0
        hit_rejection = false
        while !hit_rejection && i < person_applications.length
          if person_applications[i].kyc_required
            if person_applications[i].kyc_model != account_application.kyc_model
              person_applications[i].update(
                kyc_model: account_application.kyc_model
              )
            end
            pa =
              PersonApplications::KycRunner.new(
                person_application: person_applications[i]
              ).process

            if pa.kyc_status == PersonApplication::DENIED_STATUS
              hit_rejection = true
            end
          end
          i += 1
        end
        account_application.reload
      end

      def complete
        RedisMutex.with_lock("account_application_#{account_application.id}") do
          return false unless decision
          account_application.status = decision

          unless account_application.original_status
            account_application.original_status = decision
          end

          unless account_application.save
            errors << {
              account_application:
                "could not be saved: #{
                  account_application.errors.full_messages.join(', ')
                }"
            }

            ErrorLog.create(
              source: account_application,
              data: {
                errors: account_application.errors
              },
              location: "#{self.class.name}#process",
              message: 'account_application_decision_failed'
            )
            return false
          end

          if account_application.status == Treasury::Utils::APPROVED_STATUS
            submitter.process
          end

          # needs executed for all statuses
          AccountApplications::UpdaterJob.perform_later(
            id: account_application.id
          )
        end

        account_application.reload.tp_id.present?
      rescue RedisMutex::LockError
        false
      end

      def submitter
        @submitter ||=
          if account_application.additional?
            AccountApplications::Tp::Submitters::Additional.new(
              account_application: account_application
            )
          else
            AccountApplications::Tp::Submitters::Standard.new(
              account_application: account_application
            )
          end
      end

      # If all approved, approve the app
      # if any are rejected, reject the app
      # if any are manual review, manual review the app
      def decision
        return @decision if @decision
        statuses = person_applications.map(&:kyc_status)
        @decision =
          if statuses.uniq == [PersonApplication::APPROVED_STATUS]
            Treasury::Utils::APPROVED_STATUS
          elsif statuses.include?(PersonApplication::DENIED_STATUS)
            Treasury::Utils::REJECTED_STATUS
          elsif statuses.include?(PersonApplication::MANUAL_REVIEW_STATUS)
            Treasury::Utils::MANUAL_REVIEW
          end
      end
    end
  end
end
