module Kyc
  module ManualReview
    class OutcomeMapper
      PERSONAL_INFO = [
        'Driver’s License',
        'state ID',
        'passport',
        'birth certificate'
      ]
      ADDRESS_ISSUE = [
        'Govt-Issued ID with your current address',
        'bank or credit card statement showing your name and current address',
        'utility bill showing your name and current address',
        'tax return showing your name and current address'
      ]
      SSN_ISSUE = [
        'Govt-Issued ID AND one of the following:',
        'social security card',
        'Permanent Resident card',
        'tax return'
      ]
      UNKNOWN = ['Driver’s License', 'State ID', 'Passport']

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
        codes.map do |c|
          reqs = MAPPING[c].dup
          if reqs == SSN_ISSUE
            first = reqs.shift
            "#{first} #{reqs.to_sentence(last_word_connector: ', or ')}"
          else
            reqs.to_sentence(last_word_connector: ', or ')
          end
        end.uniq
      end
    end
  end
end
