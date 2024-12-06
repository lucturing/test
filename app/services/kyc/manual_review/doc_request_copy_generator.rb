module Kyc
  module ManualReview
    class DocRequstCopyGenerator
      PERSONAL_INFO = 'PERSONAL_INFO'
      ADDRESS_ISSUE = 'ADDRESS_ISSUE'
      SSN_ISSUE = 'SSN_ISSUE'
      UNKNOWN = 'UNKNOWN'

      # {"Fraud Review","DOB Miskey","Denied KYC","Address Not Verified","Name Not Verified","SSN Not Verified"}

      def initialize(kyc_datum:)
        @kyc_datum = kyc_datum
      end

      def codes
        kyc_datum.outcome_reasons.map(&:downcase)
      end

      def ssn_failed?
        codes.include?('ssn not verified') || codes.include?('ssn warning') || codes.include?('ssn miskey')
      end

      def dob_failed?
        codes.include?('dob not verified') || codes.include?('dob miskey')
      end

      def fraud_risk?
        codes.include?('fraud risk')
      end

      def address_failed?
        codes.include?('address not verified') || codes.include?('address warning')
      end

      def name_failed?
        codes.include?('name not verified')
      end

      def email_copy
        if ssn_failed? && address_failed?
          {
            request: 'Please send us ALL of the documents below to review so we can complete your application:',
            documents: [
              'Social Security Card or W2',
              "Government-issued ID (Driver's License, State ID)",
              "If your ID does not have the #{kyc_datum.user.profile.address} address you applied with, please provide your ID as well as one of the below documents showing your information and that address:",
              [
                'Mortgage, Rent, or Utility Bill',
                'Bank Statement',
                'W-2 Form'
              ]

            ]
          }
        elsif address_failed? || fraud_risk?
          {
            request: 'Please send us the documents below to review so we can complete your application:',
            documents: [
              "Government-issued ID (Driver's License, State ID)",
              "If your ID does not have the #{kyc_datum.user.profile.address} address you applied with, please provide your ID as well as one of the below documents showing your information and that address:",
              [
                'Mortgage, Rent, or Utility Bill',
                'Bank Statement',
                'W-2 Form'
              ]
            ]
          }
        elsif ssn_failed?
          {
            request: 'Please send us both of the documents below to review so we can complete your application:',
            documents: [
              'Social Security Card or W2',
              "Government-issued ID (Driver's License, State ID, Passport, or Birth Certificate"
            ]
          }
        else
          {
            request: 'Please send us the documents below to review so we can complete your application:',
            document: [
              "Government-issued ID (Driver's License, State ID, Passport, or Birth Certificate"
            ]
          }
        end
      end
    end
  end
end
