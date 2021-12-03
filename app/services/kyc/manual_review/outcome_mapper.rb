module Kyc
  module ManualReview
    class OutcomeMapper
      PERSONAL_INFO = 'PERSONAL_INFO'
      ADDRESS_ISSUE = 'ADDRESS_ISSUE'
      SSN_ISSUE = 'SSN_ISSUE'
      UNKNOWN = 'UNKNOWN'

      MAPPING =
        Hash
          .new(UNKNOWN)
          .tap do |h|
            h.merge!(
              'Name Not Verified' => PERSONAL_INFO,
              'DOB Not Verified' => PERSONAL_INFO,
              'DOB Miskey' => PERSONAL_INFO,
              'Fraud Risk' => PERSONAL_INFO,
              'Address Not Verified' => ADDRESS_ISSUE,
              'Address Warning' => ADDRESS_ISSUE,
              'SSN Not Verified' => SSN_ISSUE,
              'SSN Warning' => SSN_ISSUE,
              'SSN Miskey' => SSN_ISSUE
            )
          end
          .freeze
      GOVT_ID_COPY =
        'Govt-issued ID (Driver’s License, state ID, passport, or birth certificate)'
      ADDRESS_COPY = <<~COPY
        #{GOVT_ID_COPY}
        **If the address on your ID is not what you applied with, please also include one address verification document from the following list:**  
        Bank or credit card statement, utility bill, or tax return showing your name and current address  
      COPY
      SSN_COPY = <<~COPY
        Social Security Card or W2  
        **AND**  
        #{GOVT_ID_COPY}
      COPY
      ADDRESS_AND_SSN_COPY = <<~COPY
        Social Security Card or W2\n
        **AND**\n
        #{GOVT_ID_COPY}\n
        **If the address on your ID is not what you applied with, please also include one address verification document from the following list:**\n
        Bank or credit card statement, utility bill, or tax return showing your name and current address\n
      COPY

      attr_reader :codes

      def initialize(codes)
        @codes = codes
      end

      def human_readable
        case reasons.sort
        when [ADDRESS_ISSUE]
          ADDRESS_COPY
        when [PERSONAL_INFO]
          GOVT_ID_COPY
        when [SSN_ISSUE], [PERSONAL_INFO, SSN_ISSUE]
          SSN_COPY
        when [ADDRESS_ISSUE, PERSONAL_INFO]
          ADDRESS_COPY
        when [ADDRESS_ISSUE, SSN_ISSUE],
             [ADDRESS_ISSUE, PERSONAL_INFO, SSN_ISSUE]
          ADDRESS_AND_SSN_COPY
        else
          GOVT_ID_COPY
        end
      end

      def reasons
        codes
          .map { |c| MAPPING[c] }
          .uniq
          .tap do |raw_mapping|
            # Do not include "unknown" reqs if other reqs are present
            raw_mapping.delete UNKNOWN if raw_mapping.length > 1
          end
          .presence || [UNKNOWN]
      end
    end
  end
end
