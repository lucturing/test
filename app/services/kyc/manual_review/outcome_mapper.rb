module Kyc
  module ManualReview
    class OutcomeMapper
      PERSONAL_INFO =
        [
          'Driver’s License',
          'state ID',
          'passport',
          'birth certificate'
        ].to_sentence(last_word_connector: ', or ').freeze

      ADDRESS_ISSUE =
        [
          'Govt-Issued ID with your current address',
          'bank or credit card statement showing your name and current address',
          'utility bill showing your name and current address',
          'tax return showing your name and current address'
        ].to_sentence(last_word_connector: ', or ').freeze

      SSN_ISSUE =
        'Govt-Issued ID AND one of the following: ' +
          [
            'Social security card',
            'Permanent Resident card',
            'tax return'
          ].to_sentence(last_word_connector: ', or ').freeze

      UNKNOWN =
        ['Driver’s License', 'state ID', 'passport'].to_sentence(
          last_word_connector: ', or '
        ).freeze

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

      attr_reader :codes

      def initialize(codes)
        @codes = codes
      end

      def human_readable
        raw_mapping = codes.map { |c| MAPPING[c].dup }.uniq

        # Do not include "unknown" reqs if other reqs are present
        if raw_mapping.length > 1 && raw_mapping.include?(UNKNOWN)
          raw_mapping -= [UNKNOWN]
        end

        raw_mapping
      end
    end
  end
end
