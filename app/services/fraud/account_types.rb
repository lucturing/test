module Fraud
  class AccountTypes
    SAVING = 'saving'
    CHECKING = 'checking'
    OTHER = 'other'

    ACCOUNT_TYPES =
      Hash
        .new(OTHER)
        .merge('saving' => SAVING, 'savings' => SAVING, 'checking' => CHECKING)

    class << self
      def coerce(account_type)
        ACCOUNT_TYPES[account_type]
      end
    end
  end
end
