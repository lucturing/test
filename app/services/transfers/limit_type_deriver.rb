module Transfers
  class LimitTypeDeriver
    class << self
      def which_for(transfer)
        new(transfer: transfer).determination
      end
    end

    attr_reader :transfer

    def initialize(transfer:)
      @transfer = transfer
    end

    def provider
      @provider ||=
        transfer.provider || Transfers::ProviderDeriver.which_for(transfer)
    end

    def determination
      if provider == Transfer::ACH_KEY
        if transfer.to_type == 'Counterparty'
          LimitRestriction::ACH_CREDIT_KEY
        elsif transfer.from_type == 'Counterparty'
          LimitRestriction::ACH_DEBIT_KEY
        elsif transfer
          ### @todo - hook this up to checking for automation plus
          LimitRestriction::AUTOMATION_ACH_CREDIT_KEY
        end
      elsif provider == Transfer::WIRE_KEY
        LimitRestriction::WIRE_KEY
      elsif provider == Transfer::CHECK_ISSUE_KEY
        LimitRestriction::CHECK_ISSUE_KEY
      elsif provider == Transfer::ZETA_ACH_KEY
        LimitRestriction::ZETA_ACH_KEY
      elsif provider == Transfer::BOOK_KEY
        LimitRestriction::BOOK_KEY
      elsif provider == Transfer::ZETA_BOOK_KEY
        LimitRestriction::ZETA_BOOK_KEY
      else
        'unknown'
      end
    end
  end
end
