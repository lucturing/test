module Transfers
  class LimitTypeDeriver
    class << self
      def self.which_for(transfer)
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
        if to_type == 'Counterparty'
          Accounts::LimitsSetup::ACH_CREDIT_KEY
        elsif from_type == 'Counterparty'
          Accounts::LimitsSetup::ACH_DEBIT_KEY
        end
      elsif provider == Transfer::WIRE_KEY
        Accounts::LimitsSetup::WIRE_KEY
      elsif provider == Transfer::ZETA_ACH_KEY
        Accounts::LimitsSetup::ZETA_ACH_KEY
      elsif provider == Transfer::BOOK_KEY
        Accounts::LimitsSetup::BOOK_KEY
      elsif provider == Transfer::ZETA_BOOK_KEY
        Accounts::LimitsSetup::ZETA_BOOK_KEY
      else
        nil
      end
    end
  end
end
