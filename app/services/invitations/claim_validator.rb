module Invitations
  class ClaimValidator
    attr_reader :invitation, :errors

    delegate :account, :existing_user, to: :invitation

    def initialize(invitation:)
      @invitation = invitation
      @errors = []
      check_errors
    end

    def check_errors
      return if invitation.new_joint?

      if invitation.claimed?
        @errors << {
          invitation: 'Sorry, this invitation has already been claimed.'
        }
      end
      if invitation.expired?
        @errors << { invitation: 'Sorry, this invitation has expired.' }
      end

      if account
        if existing_user && account.user_ids.include?(existing_user.id)
          @errors << {
            user_already_joined:
              "Sorry, looks like you've already joined this account."
          }
        end

        if account.locked?
          @errors << {
            account_locked:
              "Sorry, this account currently can't be joined. Please contact your Concierge."
          }
        end

        if account.submitted_for_closure? || account.closed?
          @errors << {
            account_closed:
              "Sorry, this account currently can't be joined. Please contact your Concierge."
          }
        end

        if account.individual?
          @errors << {
            account_ineligible:
              "Sorry, this account currently can't be joined. Please contact your Concierge."
          }
        end

        if account.household.subscriptions.active.empty?
          @errors << {
            household_unsubscribed:
              "Sorry, this account currently can't be joined. Please contact your Concierge."
          }
        end

        subscription = account.household.subscriptions.active.first
        household_member_count = account.household.members.count
        account_owner_count = account.owners.count

        if !subscription.has_paid?
          if household_member_count >= Household::DEFAULT_MAX_MEMBERS
            @errors << {
              household_subscription:
                "Sorry, this account currently can't be joined. Please contact your Concierge."
            }
          end
        else
          # has been paid
          if household_member_count >= account.household.max_member_count
            @errors << {
              household_max_members:
                "Sorry, this account currently can't be joined. Please contact your Concierge."
            }
          end
          if account.owners.count >= Account::MAX_PARTICIPANTS
            @errors << {
              account_max_owners:
                "Sorry, this account currently can't be joined. Please contact your Concierge."
            }
          end
        end
      end

      if existing_user
        FraudValidator
          .new(user: existing_user)
          .errors
          .each { |error| @errors << error }
      end
    end
  end
end
