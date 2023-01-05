require 'rails_helper'

RSpec.describe Fraud::SubmitOnboardingData,
               :include_vault_client,
               :mock_sardine do
  describe '#process' do
    let!(:user) { create :user, :with_partner, :with_account }
    subject { described_class.new(user: user) }

    # disabled 1/5/2023
    # before do
    #   user.profile.update!(
    #     ssn_token: 'tkn_123456',
    #     city: 'Kingston',
    #     date_of_birth: '01/01/01',
    #     mailing_city: 'Noodle',
    #     mailing_state: 'AZ',
    #     mailing_street_address_1: '123 Wow St',
    #     mailing_street_address_2: nil,
    #     mailing_zipcode: '12345',
    #     state: 'NY',
    #     street_address_1: '321 Cool Ln.',
    #     street_address_2: 'Apt 2',
    #     zipcode: '54321'
    #   )
    # end

    # it 'submits user onboarding data' do
    #   expect(vault_client.sardine_customer_api)
    #     .to(receive(:submit_onboarding_info))
    #     .with(
    #       params: {
    #         session_key: user.universal_id, # 👾
    #         created_at: user.created_at,
    #         user_id: user.id,
    #         tin: user.profile.ssn_token,
    #         first_name: user.profile.legal_first_name || user.first_name,
    #         last_name: user.last_name,
    #         date_of_birth: user.profile.date_of_birth,
    #         street1: user.profile.address.street_line_1,
    #         street2: user.profile.address.street_line_2,
    #         city: user.profile.address.city,
    #         state_abbrev: user.profile.address.state,
    #         zipcode: user.profile.address.postal_code,
    #         email_verified?: false,
    #         email: user.email,
    #         phone_number: "+1#{user.phone_number.gsub(/\D+/i, '')}",
    #         phone_verified?: false,
    #         mailing_street1: user.profile.mailing_address.street_line_1,
    #         mailing_street2: user.profile.mailing_address.street_line_2,
    #         mailing_city: user.profile.mailing_address.city,
    #         mailing_state_abbrev: user.profile.mailing_address.state,
    #         mailing_zipcode: user.profile.mailing_address.postal_code
    #       }
    #     )
    #   subject.process
    # end
  end
end
