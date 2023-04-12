module AccountApplications
  module Submitters
    module Tp
      class V1
        attr_reader :account_application, :errors, :response

        delegate :person_applications, to: :account_application

        def initialize(account_application:)
          @account_application = account_application
          @errors = []
        end

        def process
          submit_account_application
          Canary::Feeder.trigger(
            'account_applications.submission_checker',
            {
              id: account_application.id,
              async: true,
              wait_until: 5.minutes.from_now
            }
          )
          account_application.tp_id.present?
        end

        def submit_account_application
          retry_count = 0
          while account_application.tp_id.nil? && retry_count <= 5
            @response =
              account_application.vault_client.apply_api.create(
                idempotency_key: account_application.idempotency_key,
                params: submission_params
              )
            if response.success? && response.data.id
              handle_success
            else
              retry_count += 1
            end
          end

          if !response.success?
            ErrorLog.create(
              source: account_application,
              data: response.to_h,
              location: "#{self.class.name}#process",
              message: 'application_submission_failed'
            )
            errors << {
              account_application:
                "AccountApplication #{
                  account_application.id
                } could not be created via API: Received status #{
                  response.status
                }, body #{response.data.to_h}"
            }
          end
        end

        def handle_success
          account_application.update(
            status: response.data.status,
            tp_id: response.data.id
          )
          AccountApplications::UpdaterJob.perform_later(
            id: account_application.id
          )
          account_application
        end

        def submission_params
          return @submission_params if @submission_params
          base = {
            primary_person_application_id:
              person_applications.first.external_id,
            product: account_application.product,
            person_applications:
              person_applications.map do |app|
                { id: app.external_id, roles: %w[owner signer] }
              end
          }

          @submission_params =
            if person_applications.count == 1
              base.merge(
                account_product_id:
                  if person_applications.first.kyc_required
                    ENV.fetch('KYC_INDIVIDUAL_ACCOUNT_PRODUCT_ID')
                  else
                    ENV.fetch('KYC_EXEMPT_ACCOUNT_PRODUCT_ID')
                  end
              )
            else
              base
            end
        end
      end
    end
  end
end
