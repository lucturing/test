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
        if is_wire?
          Transfer::WIRE_KEY
        elsif is_ach?
          Transfer::ACH_KEY
        end
      elsif internal_ach?
        Transfer::ZETA_ACH_KEY
      elsif cross_account? || internal_adjustment?
        Transfer::BOOK_KEY
      elsif internal_only?
        Transfer::ZETA_BOOK_KEY
      else
        nil
      end
    end

    # wires ONLY go from our account out to the wire network, not inbound
    def is_wire?
      to.is_a?(Counterparty) && to.wire?
    end

    def is_ach?
      if from.is_a?(Counterparty)
        from.ach?
      elsif to.is_a?(Counterparty)
        to.ach?
      else
        false
      end
    end

    def internal_ach?
      from.is_a?(Account) && to.is_a?(Account) &&
        from.external_id != to.external_id && from.bank_client != to.bank_client
    end

    def internal_adjustment?
      (from.is_a?(InternalAccount) && to.is_a?(Account)) ||
        (from.is_a?(Account) && to.is_a?(InternalAccount))
    end

    def involves_counterparty?
      from.is_a?(Counterparty) || to.is_a?(Counterparty)
    end

    def cross_account?
      if from.is_a?(Account) && to.is_a?(Account) &&
           from.external_id != to.external_id
        true
      elsif from.is_a?(Account) && to.is_a?(Subaccount) &&
            from.external_id != to.account.external_id
        true
      elsif from.is_a?(Subaccount) && to.is_a?(Account) &&
            from.account.external_id != to.external_id
        true
      elsif from.is_a?(Subaccount) && to.is_a?(Subaccount) &&
            from.account.external_id != to.account.external_id
        true
      else
        false
      end
    end

    def internal_only?
      return false if involves_counterparty? || cross_account?
      if from.is_a?(Subaccount) && to.is_a?(Subaccount) &&
           from.account.external_id == to.account.external_id
        true
      elsif from.is_a?(Subaccount) && to.is_a?(Account) &&
            from.account.external_id == to.external_id
        true
      elsif from.is_a?(Account) && to.is_a?(Subaccount) &&
            from.external_id == to.account.external_id
        true
      else
        false
      end
    end
  end
end
