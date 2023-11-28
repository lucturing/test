module AccountApplications
  module Updaters
    module Tp
      module Responders
        module Standard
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

              account_application.update(to_update)

              unless account_application.skip_notifications?
                account_application.users.map { |u| notify_user(u) }
              end
            end

            def notify_user(user)
              return if account_application.skip_notifications
              event_already_exists =
                ActivityEvent
                  .where(event: Activity::Accounts::Denied::EVENT, user: user)
                  .select { |ae| ae.meta['id'] == account_application.id }
                  .present?

              return if event_already_exists
              ActivityEvent.create(
                event: Activity::Accounts::Denied::EVENT,
                user: user,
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
