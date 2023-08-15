module AccountApplications
  module Tp
    module Submitters
      class Standard
        attr_reader :account_application, :errors, :response

        delegate :person_applications, to: :account_application

        def initialize(account_application:)
          @account_application = account_application
          @errors = []
        end

        def process
          retry_count = 0
          while account_application.tp_id.nil? && retry_count <= 5
            @response =
              account_application.vault_client.apply_api.create(
                idempotency_key: account_application.idempotency_key,
                params: submission_params
              )

            if response.success? && response.data.id
              account_application.update(tp_id: response.data.id)
            else
              ErrorLog.create(
                source: account_application,
                data: response.to_h,
                location: "#{self.class.name}#process",
                message: 'application_submission_failed'
              )
              retry_count += 1
            end
          end

          if !response.success?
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

        def submission_params
          {
            primary_person_application_id:
              person_applications.first.external_id,
            product: account_application.product,
            person_applications:
              person_applications.map do |app|
                { id: app.external_id, roles: %w[owner signer] }
              end,
            account_product_id: ENV.fetch('TP_KYC_EXEMPT_ID')
          }
        end
      end
    end
  end
end
