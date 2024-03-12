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
              Accounts::OwnerAssigner.new(account: account, user: user).process

              # Add any product features
              UserFeature.set_up_for(user)

              # Add to the team
              Teams::Updater.new(account.team, members: [user]).update

              account.reload # ensure account object is updated
              account.household.assign_roles_to_team_members # ensure user is added to household

              account_application.update(
                status: Treasury::Utils::APPROVED_STATUS,
                final_decisioned_at: Time.current,
                account_id: account.id
              )

              unless account_application.skip_notifications?
                Notifications::Event.instrument(
                  Notifications::Event::ACCOUNT_APPROVED,
                  account_id: account.id,
                  user_id: user.id
                )
                AccountApplicationMailer.additional_approved(
                  user: user,
                  account: account
                )
              end
              account_application.save
            end

            def issue_cards
              Cards::VirtualIssuer.new(account: account, user: user)

              # physical cards
              if account_application.automatically_issue_cards?
                recorder =
                  Cards::IssuanceRecorder.new(
                    user: user,
                    account: account,
                    skip_auto_enqueue: true,
                    card_product:
                      CardProduct.default_physical(
                        bank_client: account.bank_client,
                        account_type: account.account_type
                      )
                  )
                cir = recorder.issue_new_card
                return if recorder.errors.present? || !cir.persisted?

                issuer = Cards::Issuer.new(card_issue_record: cir)
                issuer.process
              end
            end
          end
        end
      end
    end
  end
end
