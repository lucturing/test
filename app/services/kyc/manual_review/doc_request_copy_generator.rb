module Kyc
  module ManualReview
    class DocRequestCopyGenerator
      PERSONAL_INFO = 'PERSONAL_INFO'
      ADDRESS_ISSUE = 'ADDRESS_ISSUE'
      SSN_ISSUE = 'SSN_ISSUE'
      UNKNOWN = 'UNKNOWN'

      attr_reader :kyc_datum

      # {"Fraud Review","DOB Miskey","Denied KYC","Address Not Verified","Name Not Verified","SSN Not Verified"}

      def initialize(kyc_datum:)
        @kyc_datum = kyc_datum
      end

      def codes
        (kyc_datum.outcome_reasons || []).map(&:downcase)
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
        copy = if ssn_failed? && address_failed?
                 <<~EOF.chomp
                   <p>
                     <strong>Please send us ALL of the documents below to review so we can complete your application:</strong>
                     <ul>
                       <li>Social Security Card or W2</li>
                       <li>Government-issued ID (Driver's License, State ID)</li>
                       <li>
                         If your ID does not have the {INSERT_ADDRESS} address you applied with, please provide your ID as well as one of the below documents showing your information and that address:
                         <ul>
                           <li>Mortgage, Rent, or Utility Bill</li>
                           <li>Bank Statement</li>
                           <li>W-2 Form</li>
                         </ul>
                       </li>
                       </ul>
                     </p>
                 EOF

               elsif address_failed? || fraud_risk?
                 <<~EOF.chomp
                   <p>
                     <strong>Please send us the documents below to review so we can complete your application:</strong>
                     <ul>
                       <li>Government-issued ID (Driver's License, State ID)</li>
                       <li>
                         If your ID does not have the {INSERT_ADDRESS} address you applied with, please provide your ID as well as one of the below documents showing your information and that address:
                         <ul>
                           <li>Mortgage, Rent, or Utility Bill</li>
                           <li>Bank Statement</li>
                           <li>W-2 Form</li>
                         </ul>
                       </li>
                       </ul>
                     </p>
                 EOF
               elsif ssn_failed?
                 <<~EOF.chomp
                   <p>
                     <strong>Please send us both of the documents below to review so we can complete your application:</strong>
                     <ul>
                       <li>Social Security Card or W2</li>
                       <li>Government-issued ID (Driver's License, State ID)</li>
                      </ul>
                    </p>
                 EOF
               else
                 <<~EOF.chomp
                   <p>
                     <strong>Please send us the documents below to review so we can complete your application:</strong>
                     <ul>
                       <li>Government-issued ID (Driver's License, State ID)</li>
                      </ul>
                    </p>
                 EOF
               end

        copy.gsub('{INSERT_ADDRESS}',
                  address)
      end

      def address
        if kyc_datum.user
          kyc_datum.user.profile.address.to_address_line
        elsif kyc_datum.companion
          kyc_datum.companion.address.to_address_line
        end
      end
    end
  end
end
