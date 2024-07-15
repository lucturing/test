module AccountApplications
  module Updaters
    module Tp
      module Responders
        module Companion
          class Rejected
            attr_reader :account_application, :data

            def initialize(account_application:, data:)
              @account_application = account_application
              @data = data
            end

            def companion
              # companion applications only have one user
              account_application.person_applications.first.user
            end

            def process
              return unless data.status == Treasury::Utils::REJECTED_STATUS

              to_update = { status: data.status }

              unless account_application.original_status
                to_update[:original_status] =
                  Treasury::Utils::REJECTED_STATUS
              end

              unless account_application.final_decisioned_at
                to_update[:final_decisioned_at] =
                  Time.current
              end

              account_application.update(to_update)

              unless account_application.skip_notifications?
                account_application.result_account.owners.map do |owner|
                  AccountApplicationMailer.rejected_companion(
                    user: owner, account: account_application.result_account, companion:
                  ).deliver
                end
              end

              ::Companions::Destroyer.new(
                companion:,
                deleter: Admin.system_account
              ).process
            end
          end
        end
      end
    end
  end
end
