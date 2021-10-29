module Accounts
  class Locker
    attr_accessor :account

    def initialize(account:)
      @account = account
    end

    def lock(lock_type: 'hard')
      return false if lock_type == account.lock_type

      account.update(zeta_locked_at: Time.current, lock_type: lock_type)
      SystemLog.create(
        context: 'warn',
        event: 'account_locked',
        message: 'Account has been locked',
        object: account,
        data: {
          lock_type: lock_type
        }
      )
      account.users.map do |user|
        next if user.locked?
        user.update(locked_at: Time.current, locked_by: Admin.system_account)
        suspend_cards if lock_type == 'hard'
        ActivityEvent.create(
          event: Activity::Users::AccountLocked::EVENT,
          user: user,
          meta: {
            id: account.id
          }
        )
        Mailers::AccountMailer.locked(user: user).deliver
      end
    end

    def unlock
      return false unless account.zeta_locked_at.present?
      account.update(zeta_locked_at: nil, lock_type: nil)
      SystemLog.create(
        context: 'warn',
        event: 'account_unlocked',
        message: 'Account has been unlocked',
        object: account
      )
      account.users.map do |user|
        next unless user.locked?
        user.update(locked_at: nil, locked_by: nil)
        unsuspend_cards
        ActivityEvent.create(
          event: Activity::Users::AccountUnlocked::EVENT,
          user: user,
          meta: {
            id: account.id
          }
        )
        Mailers::AccountMailer.unlocked(user: user).deliver
      end
    end

    def suspend_cards
      account
        .cards
        .activated
        .map do |card|
          Cards::Updater
            .new(card: card, user: card.user)
            .update_status(new_status: 'suspended', skip_notification: true)
          card.update(locked_by_account_at: Time.current)

          SystemLog.create(
            context: 'warn',
            event: 'card_suspended',
            message: 'Card suspended from account lock',
            object: card
          )
        end
    end

    def unsuspend_cards
      cards =
        account
          .cards
          .where(status: 'suspended')
          .where.not(locked_by_account_at: nil)
      cards.map do |card|
        updater = Cards::Updater.new(card: card, user: card.user)
        updater.update_status(new_status: 'active', skip_notification: true)
        card.update(locked_by_account_at: nil)

        SystemLog.create(
          context: 'info',
          event: 'card_reactivated',
          message: 'Card reactivated from account unlock',
          object: card
        )
      end
    end
  end
end
