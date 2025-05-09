module Accounts
  class Locker
    HARD_KEY = 'hard'

    attr_accessor :account, :lock_type, :reason

    def initialize(account:, lock_type: nil, reason: nil)
      @account = account
      @lock_type = lock_type
      @reason = reason
    end

    def lock(lock_causing_object: nil, no_notify: false, system_locked: false)
      return false if lock_type == account.lock_type || account.closed?

      account.update(
        zeta_locked_at: Time.current,
        lock_type:,
        lock_reason: reason
      )
      SystemLog.create(
        context: 'warn',
        event: 'account_locked',
        message: 'Account has been locked',
        source: account,
        data: {
          lock_type:,
          lock_reason: reason,
          lock_causing_object_id: lock_causing_object&.id,
          lock_causing_object_type: lock_causing_object&.class&.to_s
        }
      )
      if lock_causing_object.is_a?(Transfer) &&
         lock_causing_object.from.is_a?(Counterparty)
        lock_causing_object.from.update_risk_score(
          Counterparty::HIGH_RISK_SCORE
        )
      end

      account.users.map do |user|
        next if user.locked?

        user.update(locked_at: Time.current, locked_by: Admin.system_account)
        suspend_cards if lock_type == HARD_KEY
        # AccountMailer.locked(user: user).deliver unless no_notify
      end

      # ActivityEvent.create(
      #   event: Activity::Users::AccountLocked::EVENT,
      #   user: account.users.first,
      #   meta: {
      #     id: account.id,
      #     lock_causing_object_id: lock_causing_object&.id,
      #     lock_causing_object_type: lock_causing_object&.class&.to_s
      #   }
      # )

      # if system_locked
      #   Canary::Escalations::Cx.notify(
      #     summary: 'Account has been locked by Zeta',
      #     data: {
      #       account_id: account.id,
      #       lock_causing_object_id: lock_causing_object&.id,
      #       lock_causing_object_type: lock_causing_object&.class&.to_s
      #     }
      #   )
      # end
    end

    def unlock(no_notify: false)
      return false unless account.zeta_locked_at.present? || account.closed?

      account.update(zeta_locked_at: nil, lock_type: nil, lock_reason: nil)
      SystemLog.create(
        context: 'warn',
        event: 'account_unlocked',
        message: 'Account has been unlocked',
        source: account
      )

      account.users.map do |user|
        next unless user.locked?

        user.update(locked_at: nil, locked_by: nil)
        unsuspend_cards
        AccountMailer.unlocked(user:).deliver unless no_notify
      end

      ActivityEvent.create(
        event: Activity::Users::AccountUnlocked::EVENT,
        user: account.users.first,
        meta: {
          id: account.id
        }
      )
    end

    def request_bank_lock(reason:)
      return false unless Account::BANK_LOCK_REASONS.include?(reason)

      account.vault_client.account_api.request_lock(
        account:,
        reason:
      )
    end

    def request_bank_unlock
      account.vault_client.account_api.request_unlock(account:)
    end

    def suspend_cards
      account
        .cards
        .active
        .map do |card|
          Cards::Updater
            .new(card:, user: card.user)
            .update_status(new_status: Card::SUSPENDED, skip_notification: true)
          card.update(locked_by_account_at: Time.current)
          ::Cards::AdminFreeze.new(card:, admin: Admin.system_account)
                              .apply
          SystemLog.create(
            context: 'warn',
            event: 'card_suspended',
            message: 'Card suspended from account lock',
            source: card
          )
        end
    end

    def unsuspend_cards
      cards =
        account
        .cards
        .where(status: Card::SUSPENDED)
        .where.not(locked_by_account_at: nil)
      cards.map do |card|
        updater = Cards::Updater.new(card:, user: card.user)
        updater.update_status(new_status: 'active', skip_notification: true)
        card.update(locked_by_account_at: nil)
        ::Cards::AdminFreeze.new(card:, admin: Admin.system_account)
                            .defrost

        SystemLog.create(
          context: 'info',
          event: 'card_reactivated',
          message: 'Card reactivated from account unlock',
          source: card
        )
      end
    end
  end
end
