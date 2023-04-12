module AccountApplications
  module Submitters
    module Tp
      class V2
        attr_reader :account_application, :errors, :response

        delegate :person_applications, to: :account_application

        def initialize(account_application:)
          @account_application = account_application
          @errors = []
        end

        def process
          run_kyc

          ::AccountApplications::Decisioner.new(
            account_application: account_application.reload
          ).process
        end

        def run_kyc
          i = 0
          hit_rejection = false
          while !hit_rejection && i < person_applications.length
            if person_applications[i].kyc_required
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
        end
      end
    end
  end
end
