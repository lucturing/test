module AccountApplications
  module Updaters
    module Tp
      module Responders
        module Additional
          class Approved
            attr_reader :account_application, :data, :account

            delegate :vault_client, to: :account_application

            def initialize(account_application:, data:)
              @account_application = account_application
              @account = account_application&.result_account
              @data = data
            end

            def user
              # additional applications only have one user
              account_application.person_applications.first.user
            end

            def process
              return unless data.account_id && account && user

              ErrorLog.create unless data.account_id == account.tp_id

              unless account_application.original_status
                account_application.update(
                  original_status: Treasury::Utils::APPROVED_STATUS
                )
              end

              account_application.invitations.map do |invite|
                unless invite.full_claimed_at
                  invite.update(full_claimed_at: Time.current)
                end
              end

              # Enroll in OFAC monitoring
              PersonApplications::OfacEnrollmentJob.perform_later(
                person_application_id:
                  account_application.person_applications.first.id
              )

              # Add to account ownerships
              Accounts::OwnerAssigner.new(account:, user:).process

              # Add any product features
              UserFeature.set_up_for(user)

              # Add to the team
              Teams::Updater.new(account.team, members: [user]).update

              account.reload # ensure account object is updated
              if account.individual?
                # someone new is getting added! Convert to joint.
                Accounts::TypeConverter.new(
                  account:,
                  new_account_type: Account::JOINT_TYPE
                ).process
              end

              account.household.assign_roles_to_team_members # ensure user is added to household
              account_application.update(
                status: Treasury::Utils::APPROVED_STATUS,
                final_decisioned_at: Time.current,
                account_id: account.id
              )

              # spin off async process to issue virtual card once owner ID syncs
              Users::OwnerSyncJob.perform_later(
                account_id: account.id,
                user_id: user.id
              )
              Users::EnsureVirtualCardIssuedJob.set(
                wait_until: 30.seconds.from_now
              ).perform_later(
                account_id: account.id,
                user_id: user.id
              )

              unless account_application.skip_notifications?
                ActivityEvent.create(
                  user:,
                  event: Activity::AdditionalOwners::Approved::EVENT,
                  meta: {
                    async: true,
                    id: account_application.id
                  }
                )
              end
              account_application.save
            end
          end
        end
      end
    end
  end
end
