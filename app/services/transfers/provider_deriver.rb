module Transfers
  class ProviderDeriver
    def self.which_for(transfer)
      new(transfer: transfer).determination
    end

    attr_reader :transfer
    delegate :account, :from, :to, :from_type, :to_type, to: :transfer

    def initialize(transfer:)
      @transfer = transfer
    end

    def determination
      return 'unknown' if invalid_from_or_to
      return 'unknown' if invalid_wire_configuration
      return 'unknown' if invalid_check_configuration

      if is_wire?
        Transfer::WIRE_KEY
      elsif is_check?
        Transfer::CHECK_ISSUE_KEY
      elsif is_regular_ach?
        Transfer::ACH_KEY
      elsif crossbank_ach?
        Transfer::ZETA_ACH_KEY
      elsif is_astra?
        Transfer::ASTRA_KEY
      elsif same_bank_book? || zeta_external_book?
        Transfer::BOOK_KEY
      elsif internal_book?
        Transfer::ZETA_BOOK_KEY
      else
        'unknown'
      end
    end

    def invalid_from_or_to
      !from_type.in?(Transfer::PROCESSABLE_TYPES) ||
        !to_type.in?(Transfer::PROCESSABLE_TYPES)
    end

    def involves_counterparty?
      from.is_a?(Counterparty) || to.is_a?(Counterparty)
    end

    def is_wire?
      to.is_a?(Counterparty) && to.wire?
    end

    def is_check?
      to.is_a?(Counterparty) && to.check?
    end

    def is_astra?
      (to.is_a?(Counterparty) && to.zetaContext == Transfer::ASTRA_KEY) ||
        (from.is_a?(Counterparty) && from.zetaContext == Transfer::ASTRA_KEY)
    end

    # wires ONLY go from our account out to the wire network, not inbound
    def invalid_wire_configuration
      from.is_a?(Counterparty) && from.wire?
    end

    # check transfers are never inbound (deposits use MRDC)
    def invalid_check_configuration
      from.is_a?(Counterparty) && from.check?
    end

    # just a regular straight up ACH transfer
    def is_regular_ach?
      if from.is_a?(Counterparty)
        from
      elsif to.is_a?(Counterparty)
        to
      end&.ach?
    end

    # This is an ACH but cross-bank accounts
    # This will need modified to support crossbank subaccount transfers
    def crossbank_ach?
      from.is_a?(Account) && to.is_a?(Account) &&
        from.external_id != to.external_id && from.bank_client != to.bank_client
    end

    # This is a book transfer within the TP Ledger
    def zeta_external_book?
      (from.is_a?(InternalAccount) && to.is_a?(Account)) ||
        (from.is_a?(Account) && to.is_a?(InternalAccount))
    end

    def same_bank_book?
      return false unless from&.bank_client == to&.bank_client
      valid_from = from && (from.is_a?(Account) || from.is_a?(Subaccount))
      valid_to = to && (to.is_a?(Account) || to.is_a?(Subaccount))
      return false unless valid_from && valid_to && from != to

      from.external_id != to.external_id
    end

    # This is a book in our own ledger between account and subaccounts or goals
    def internal_book?
      from_is_internal = from.is_a?(Account) || from.is_a?(Subaccount)
      to_is_internal = to.is_a?(Account) || to.is_a?(Subaccount)

      from_is_internal && to_is_internal && from.external_id == to.external_id
    end
  end
end
