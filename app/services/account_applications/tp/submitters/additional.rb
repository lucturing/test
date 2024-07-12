module AccountApplications
  module Tp
    module Submitters
      class Additional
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
              account_application.vault_client.apply_additional_api.create(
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
            account_id: account_application.result_account.tp_id,
            person_application_id:
              account_application.person_applications.first.external_id,
            role: role
          }
        end

        def role
          account_application.companion? ? 'authorized_user' : 'owner'
        end
      end
    end
  end
end
