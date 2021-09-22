module Webhooks
  class TreasuryPrime
    attr_reader :record

    def initialize(record:)
      @record = record
    end

    def obj_id
      record.params['id']
    end

    def event
      record.params['event']
    end

    def process
      # Not a real webhook currently, this drives from HT

      if event == 'transaction.update'
        a = Account.find_by(tp_id: obj_id)
        Accounts::UpdaterJob.perform_later(account_id: a.id) if a
        return true
      end

      obj =
        if event == 'account.update'
          Account.find_by(tp_id: obj_id)
        elsif event == 'ach.update' || event == 'book.update'
          Transfer.find_by(tp_id: obj_id)
        elsif event == 'apply.account-application.update'
          AccountApplication.find_by(tp_id: obj_id)
        elsif event == 'apply.account.update'
          Account.find_by(tp_id: obj_id)
        elsif event == 'billpay_payment.update'
          # nothing atm
        elsif event == 'billpay_rule.update'
          # nothing atm
        elsif event == 'check.update'
          # nothing atm
        elsif event == 'card_event.create'
          tp_card_id =
            Vault::Client
              .new(context: 'fbo')
              .card_event_api
              .find(id: obj_id)
              &.data
              &.card_id
          Card.find_by(tp_id: tp_card_id).account if tp_card_id
        elsif event == 'check_deposit.update'
          CheckDeposit.find_by(tp_id: obj_id)
        elsif event == 'counterparty.update'
          ExternalKey.find_by(token: obj_id)&.source
        elsif event == 'person.update'
          PersonApplication.find_by(external_id: obj_id)&.user
        elsif event == 'setting.update'
          # nothing atm
        elsif event == 'wire.update'
          Transfer.find_by(tp_id: obj_id)
        end
      return unless obj

      if obj.is_a?(Account) && obj.last_updated_at &&
           obj.last_updated_at >= 5.minutes.ago
        return true
      end

      if obj.respond_to?(:update_from_tp)
        obj.update_from_tp
      elsif obj.respond_to?(:update_from_source)
        obj.update_from_source
      end
    end
  end
end
