module AccountApplications
  module Updaters
    module Tp
      module Responders
        module Additional
          class Rejected
            attr_reader :account_application, :data
            attr_accessor :account

            delegate :vault_client, to: :account_application

            def initialize(account_application:, data:)
              @account_application = account_application
              @data = data
            end

            def needs_sre?
              account_application
                .users
                .select { |u| u.accounts.open.present? }
                .present?
            end

            def process
              if needs_sre?
                ErrorLog.create(
                  location: "#{self.class}#process",
                  source: account_application,
                  message: 'Additional Owner Application Rejected',
                  escalation: ErrorLog::SRE_ESCALATION,
                  data: {
                    account_application_id: account_application.id,
                    data: data
                  }
                )
              end

              AccountApplications::Updaters::Tp::Responders::Standard::Rejected
                .new(account_application: account_application, data: data)
                .process
            end
          end
        end
      end
    end
  end
end
