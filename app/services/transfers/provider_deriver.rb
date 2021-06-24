module Transfers
  class ProviderDeriver
    def self.which_for(transfer)
      new(transfer: transfer).determination
    end

    attr_reader :transfer
    delegate :account, :from, :to, :disbursements, to: :transfer

    def initialize(transfer:)
      @transfer = transfer
    end

    def determination
      if involves_counterparty?
        Transfer::ACH_KEY
      elsif between_bank_accounts?
        Transfer::BOOK_KEY
      elsif internal_only?
        Transfer::ZETA_BOOK_KEY
      else
        nil
      end
    end

    def involves_counterparty?
      from.is_a?(Counterparty) || to.is_a?(Counterparty)
    end

    def between_bank_accounts?
      from.is_a?(Account) && to.is_a?(Account) &&
        from.external_id != to.external_id
    end

    def internal_only?
      !involves_counterparty? && !between_bank_accounts?
    end
  end
end
