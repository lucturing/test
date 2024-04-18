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

            def process
              return unless data.status == Treasury::Utils::REJECTED_STATUS
              to_update = { status: data.status }

              unless account_application.original_status
                to_update[:original_status] = Treasury::Utils::REJECTED_STATUS
              end

              unless account_application.final_decisioned_at
                to_update[:final_decisioned_at] = Time.current
              end

              account_application.invitations.map do |invite|
                unless invite.full_claimed_at
                  invite.update(full_claimed_at: Time.current)
                end
                unless invite.deleted_at
                  invite.update(
                    deleted_at: Time.current,
                    deleter: Admin.system_account
                  )
                end
              end

              account_application.update(to_update)

              unless account_application.skip_notifications?
                account_application.users.map do |u|
                  ActivityEvent.create(
                    event: Activity::Accounts::Denied::EVENT,
                    user: u,
                    meta: {
                      id: account_application.id
                    }
                  )
                  account_application
                    .result_account
                    .users
                    .map do |u|
                      ActivityEvent.create(
                        event:
                          Activity::AdditionalOwners::ApplicationDeniedOwnerNotifier::EVENT,
                        user: u,
                        meta: {
                          id: account_application.id
                        }
                      )
                    end
                end
              end
            end
          end
        end
      end
    end
  end
end
