module AccountApplications
  module Updaters
    module Tp
      module Responders
        module Standard
          class Approved
            attr_reader :account_application, :data
            attr_accessor :account

            delegate :vault_client, to: :account_application

            def initialize(account_application:, data:)
              @account_application = account_application
              @data = data
            end

            def process
              return unless data.account_id && id_is_free?
              return if account_application.additional?

              unless account_application.original_status
                account_application.update(
                  original_status: Treasury::Utils::APPROVED_STATUS
                )
              end

              account_application.person_applications.map do |pa|
                # exists for V1 compat.
                unless pa.approved?
                  pa.update(kyc_status: PersonApplication::APPROVED_STATUS)
                end
                # Handle closing out manual review conversations
                next unless pa.conversation

                Kyc::ManualReview::ConversationArchiver.new(
                  conversation: pa.conversation
                ).process
              end

              @account =
                account_application.create_account(account_creation_params)

              return false unless account&.persisted?

              handle_assignments_and_harness
              issue_cards
              notify_users
              record_analytics
              finalize

              account
            end

            def id_is_free?
              Account.where(tp_id: data.account_id).empty? &&
                upstream_account_data&.id&.present? &&
                !Account.exists?(tp_id: upstream_account_data.id)
            end

            def handle_assignments_and_harness
              # sets initial caching
              account.set_routing_number(upstream_account_data.routing_number)
              account.set_account_number(upstream_account_data.account_number)

              account_application.users.map do |user|
                Accounts::OwnerAssigner.new(account:, user:)
                                       .process
                UserFeature.set_up_for(user)
              end
              Teams::AccountApplicationHandler.new(
                account_application,
                account.reload
              ).assign!
              Households::Assigner.new(
                team: account.reload.team,
                new_household_id: account_application.new_household_id
              ).process
              DeferredTransfers::Processor.process_personal_account_open(
                account:,
                async: true
              )
              HiddenTemple::Account.new(account:).upsert
            end

            def issue_cards
              account.owners.map do |owner|
                Cards::VirtualIssuer.new(user: owner, account:).process
              end
              account.update(virtual_cards_issued_at: Time.current)

              return unless account_application.automatically_issue_cards?

              account.issue_physical_cards
            end

            def notify_users
              return if account_application.skip_notifications?

              account.owners.map do |user|
                Accounts::OwnerOnboarder.new(account:, user:)
                                        .process
              end

              AccountApplications::ApprovedMailerJob
                .set(
                  wait_until:
                    if account_application.original_status ==
                         Treasury::Utils::MANUAL_REVIEW
                      Time.current
                    else
                      30.minutes.from_now
                    end
                )
                .perform_later(id: account.id)
            end

            def record_analytics
              account_application.person_applications.each do |pa|
                AnalyticsEvent.create(
                  user: pa.user,
                  name: 'new-account-opened',
                  data: {
                    interaction: 'new-account-opened',
                    app_version: pa.user.last_app_version,
                    account_owner_count: account.owners.count,
                    account_owner_ids: account.owner_ids,
                    account_id: account.id,
                    account_type: account.account_type
                  },
                  source: 'ruby'
                )
              end
            end

            def finalize
              account_application.status = Treasury::Utils::APPROVED_STATUS
              account_application.final_decisioned_at = Time.current
              account_application.account_id = account.id

              # this is a hack to make sure the account is queryable by api
              sleep(3)
              account_application.save

              Accounts::PostCreateJob.perform_later(id: account.id)
            end

            def upstream_account_data
              @upstream_account_data ||=
                vault_client
                .account_api
                .get(account: OpenStruct.new(tp_id: data.account_id))
                &.data
            end

            def account_creation_params
              @account_creation_params ||=
                {
                  tp_id: upstream_account_data.id,
                  mask:
                    upstream_account_data
                .account_number
                .to_s
                .split('')
                .last(4)
                .join(''),
                  last_available_balance:
                    upstream_account_data.available_balance || 0,
                  name: upstream_account_data.name,
                  tp_funded: upstream_account_data.funded,
                  tp_locked: upstream_account_data.locked,
                  tp_type: upstream_account_data.account_type,
                  status: upstream_account_data.status,
                  initially_funded_at: nil,
                  bank_client: account_application.bank_client,
                  bank:
                    Bank.find_by(bank_client: account_application.bank_client),
                  account_type: account_application.account_type,
                  original_account_type: account_application.account_type,
                  account_type_updated_at: Time.current
                }
            end
          end
        end
      end
    end
  end
end
