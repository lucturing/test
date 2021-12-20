module Helpers
  module TransferHelper
    def transfer_type_and_frequency(transfer)
      freq = transfer.frequency&.humanize&.downcase
      method =
        case transfer.provider
        when Transfer::CHECK_ISSUE_KEY
          'check'
        when Transfer::WIRE_KEY
          'wire transfer'
        when Transfer::ACH_KEY
          'ACH transfer'
        else
          'transfer'
        end

      "#{freq} #{method}"
    end

    def paysomeone_recipient(transfer)
      if transfer.check?
        "#{transfer.to.name}"
      elsif transfer.wire? || transfer.ach?
        "#{transfer.to.name} (#{transfer.to.mask})"
      else
        transfer.to.nickname
      end
    end
  end
end
