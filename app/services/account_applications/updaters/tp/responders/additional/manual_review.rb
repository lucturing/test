module AccountApplications
  module Updaters
    module Tp
      module Responders
        module Additional
          class ManualReview
            attr_reader :account_application, :data
            attr_accessor :account

            delegate :vault_client, to: :account_application

            def initialize(account_application:, data:)
              @account_application = account_application
              @data = data
            end

            def process
              AccountApplications::Updaters::Tp::Responders::Standard::ManualReview
                .new(account_application: account_application, data: data)
                .process
            end
          end
        end
      end
    end
  end
end
