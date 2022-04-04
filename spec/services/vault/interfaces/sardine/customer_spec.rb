require 'rails_helper'

RSpec.describe Vault::Interfaces::Sardine::Customer do
  let(:fake_client) { instance_double('Vault::Adapters::SardineApi') }
  let(:address) { build :address }
  let(:mailing_address) { build :address }
  subject { described_class.new(client: fake_client) }

  describe '#submit_onboarding_info' do
    let(:params) do
      {
        user_id: 1,
        created_at: Time.current,
        session_key: 'sesshun kee',
        account_number: 'account_number',
        tin: 'tkn_12345',
        first_name: 'Markov',
        last_name: 'Barkov',
        date_of_birth: '02/02/02',
        street1: address.street_line_1,
        street2: address.street_line_2,
        city: address.city,
        state_abbrev: address.state,
        zipcode: address.postal_code,
        email_verified: false,
        email: 'email@email.email',
        phone_number: '+18458675309',
        phone_verified: false
      }
    end

    it 'makes the expected request' do
      data = OpenStruct.new(params)
      expect(fake_client).to receive(:post_via_proxy).with(
        resource: '/v1/customers',
        data: {
          checkpoints: %w[aml customer],
          flow: 'onboarding',
          sessionKey: data.session_key,
          created_at: data.created_at.to_datetime.strftime('%Q').to_i,
          customer: {
            id: data.user_id.to_s,
            taxId: data.tin, # we need to proxy this
            firstName: data.first_name,
            lastName: data.last_name,
            dateOfBirth: data.date_of_birth,
            address: {
              street1: data.street1,
              street2: data.street2,
              city: data.city,
              regionCode: data.state_abbrev,
              postalCode: data.zipcode
            },
            # potentially add mailing address? add to personalInfo array, source: bank_verification
            isEmailVerified: data.email_verified?,
            emailAddress: data.email,
            phone: data.phone_number,
            isPhoneVerified: data.phone_verified?
          }
        }
      )
      subject.submit_onboarding_info(params: params)
    end
  end

  describe '#submit_transaction_data' do
    let(:params) do
      {
        amount_in_cents: 100_00,
        city: address.city,
        created_at: Time.current,
        date_of_birth: '02/02/02',
        email_verified?: false,
        email: 'email@email.email',
        first_name: 'Markov',
        from_account_balance: 100_00,
        from_account_id_source: 'plaid',
        from_account_id: '1',
        from_account_number: '123456789',
        from_account_type: 'checking',
        from_routing_number: '987654321',
        last_name: 'Barkov',
        mailing_city: mailing_address.city,
        mailing_state_abbrev: mailing_address.state,
        mailing_street1: mailing_address.street_line_1,
        mailing_street2: mailing_address.street_line_2,
        mailing_zipcode: mailing_address.postal_code,
        phone_number: '+18458675309',
        phone_verified?: false,
        session_key: 'sesshun kee',
        state_abbrev: address.state,
        street1: address.street_line_1,
        street2: address.street_line_2,
        tin: 'tkn_12345',
        to_account_balance: 0_00,
        to_account_id_source: 'zeta',
        to_account_id: 2,
        to_account_number: '1020304050',
        to_account_type: 'checking',
        to_routing_number: '0504030201',
        transaction_id: 123,
        user_id: '1',
        zipcode: address.postal_code
      }
    end

    it 'makes the expected request' do
      data = OpenStruct.new(params)

      expect(fake_client).to receive(:post_via_proxy).with(
        resource: '/v1/customers',
        data: {
          checkpoints: %w[aml customer],
          flow: 'new-transaction',
          sessionKey: data.session_key,
          customer: {
            id: data.user_id.to_s,
            taxId: data.tin, # we need to proxy this
            firstName: data.first_name,
            lastName: data.last_name,
            dateOfBirth: data.date_of_birth,
            address: {
              street1: data.street1,
              street2: data.street2,
              city: data.city,
              regionCode: data.state_abbrev,
              postalCode: data.zipcode
            },
            isEmailVerified: data.email_verified?,
            emailAddress: data.email,
            phone: data.phone_number,
            isPhoneVerified: data.phone_verified?,
            personalInfo: [
              {
                source: 'bank_verification',
                firstName: data.first_name,
                lastName: data.last_name,
                street1: data.mailing_street1,
                street2: data.mailing_street2,
                city: data.mailing_city,
                regionCode: data.mailing_state_abbrev,
                postalCode: data.mailing_zipcode,
                isEmailVerified: data.email_verified?,
                emailAddress: data.email,
                phone: data.phone_number,
                isPhoneVerified: data.phone_verified?,
                dateOfBirth: data.date_of_birth
              }
            ]
          },
          transaction: {
            createdAtMillis: data.created_at.to_datetime.strftime('%Q').to_i,
            id: data.transaction_id,
            amount: data.amount_in_cents.to_f / 100,
            actionType: 'deposit',
            currencyCode: 'USD',
            paymentMethod: {
              type: 'bank',
              bank: {
                accountNumber: data.from_account_number,
                accountType: data.from_account_type,
                balance: data.from_account_balance, # last known
                balanceCurrencyCode: 'USD',
                id: data.from_account_id.to_s,
                idSource: data.from_account_id_source,
                routingNumber: data.from_routing_number,
                transferType: 'ACH'
              }
            },
            recipient: {
              source: 'bank_verification',
              paymentMethod: {
                type: 'bank',
                bank: {
                  accountNumber: data.to_account_number,
                  accountType: data.to_account_type,
                  balance: data.to_account_balance,
                  balanceCurrencyCode: 'USD',
                  id: data.to_account_id.to_s,
                  idSource: data.to_account_id_source,
                  routingNumber: data.to_routing_number,
                  transferType: 'ACH'
                }
              }
            }
          }
        }
      )
      subject.submit_transaction_data(params: params)
    end
  end
end
