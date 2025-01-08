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

    def query_path
      record.params['url'].gsub(ENV['TP_FBO_URL'], '')
    end

    def updatable_object
      @updatable_object ||=
        if event == 'account.update'
          Account.find_by(tp_id: obj_id)
        elsif event.in?(%w[ach.update book.update check.update wire.update])
          Transfer.find_by(tp_id: obj_id)
        elsif event == 'check.create'
          true
        elsif event == 'apply.account-application.update' ||
              event == 'apply.additional-person-application.update'
          AccountApplication.find_by(tp_id: obj_id)
        elsif event == 'apply.account.update'
          Account.find_by(tp_id: obj_id)
        elsif event == 'incoming_ach.create'
          account_id = if HiddenTemple::Client.online?
                         record.params['account_id']
                       else
                         Vault::Client
                           .new
                           .treasury_adapter
                           .get(resource: query_path)
                           &.data
                           &.account_id
                       end
          Account.find_by(external_id: account_id)
        elsif event == 'check.create'
          Transfers::CheckFromTreasuryPrimeCreator.new(id: obj_id)
        elsif event == 'card_event.create'
          if HiddenTemple::Client.online?
            account = Card.find_by(tp_id: obj_id)&.account
            return account if account

            tp_card_id =
              Vault::Client
              .new(context: 'fbo')
              .card_event_api
              .find(id: obj_id)
              &.data
              &.card_id
            Card.find_by(tp_id: tp_card_id).account if tp_card_id
          else
            tp_card_id =
              Vault::Client
              .new(context: 'fbo')
              .card_event_api
              .find(id: obj_id)
              &.data
              &.card_id
            Card.find_by(tp_id: tp_card_id).account if tp_card_id
          end
        elsif event == 'check_deposit.update'
          CheckDeposit.find_by(tp_id: obj_id)
        elsif event == 'counterparty.update'
          ExternalKey.find_by(token: obj_id)&.source
        elsif event == 'person.update'
          PersonApplication.find_by(external_id: obj_id)&.user
        elsif event == 'tax_document.update'
          TaxDocument.find_by(external_id: obj_id)
        elsif event == 'setting.update'
          # nothing atm
        end
    end

    def process
      # Not a real webhook currently, this comes from HT
      if event == 'transaction.update'
        a = Account.find_by(tp_id: obj_id)
        Accounts::UpdaterJob.perform_later(account_id: a.id) if a
        record.update(processed_at: Time.current)
        return true
      end

      return unless updatable_object

      if updatable_object.is_a?(Account)
        if ENV['SERVER_ENV'] == 'preprod'
          updatable_object.update_from_tp(async: true)
        elsif !updatable_object.last_updated_at ||
              updatable_object.last_updated_at.before?(30.seconds.ago)
          updatable_object.update_from_tp(async: true)
        else
          # too many updates - dont clog the queue
          record.update(processed_at: Time.current)
        end
      elsif updatable_object.respond_to?(:update_from_tp)
        updatable_object.update_from_tp
      elsif updatable_object.respond_to?(:update_from_source)
        updatable_object.update_from_source
      end
      record.update(processed_at: Time.current)
    end
  end
end
