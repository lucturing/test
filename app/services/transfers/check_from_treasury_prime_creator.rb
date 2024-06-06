module Transfers
  class CheckFromTreasuryPrimeCreator
    attr_reader :id, :errors, :counterparty, :transfer

    def initialize(id:)
      @id = id
      @errors = []
    end

    def update_from_source
      return false if existing.present?
      return false unless data&.id.present?
      return false unless data.message.include?('account closure') # only sync closure checks
      create_counterparty
      create_transfer

      unless transfer.persisted?
        ErrorLog.create(
          location: "#{self.class}#update_from_source",
          data: {
            id: id
          },
          message: 'Check from TP data could not be created',
          escalation: ErrorLog::SRE_ESCALATION
        )
      end
    end

    def existing
      @existing ||= Transfer.find_by(tp_id: id)
    end

    def data
      @data ||= Vault::Client.new.check_api.get(id: id)&.data
    end

    def account
      @account ||= Account.find_by(tp_id: data.account_id)
    end

    def create_transfer
      @transfer =
        Transfer.create(
          from: account,
          to: counterparty,
          creator: Admin.system_account,
          amount_in_cents: (BigDecimal(data['amount']) * 100).to_i,
          service: 'on-demand',
          context: 'paysomeone',
          provider: 'check_issue',
          process_on: data.check_date,
          processed_at: data.created_at,
          skip_notifications: true,
          tp_id: data.id,
          memo: data.memo,
          notes: "#{data.message} - Check Number #{data.check_number}",
          status: data.status
        )
    end

    def create_counterparty
      # create counterparty for mail a check recipient from mailing address
      @counterparty_creator =
        Counterparties::ManualCreator.new(
          user: account.users.first,
          params: {
            payment_method: 'check',
            name: data.recipient['name'],
            context: 'paysomeone',
            account_address: {
              street_line_1: data.recipient['address']['street_line_1'],
              street_line_2: data.recipient['address']['street_line_2'],
              city: data.recipient['address']['city'],
              state: data.recipient['address']['state'],
              postal_code: data.recipient['address']['postal_code']
            }
          }
        )
      @counterparty_creator.process
      @counterparty = @counterparty_creator.counterparty
    end
  end
end
