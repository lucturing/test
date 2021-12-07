require 'rails_helper'

RSpec.describe Counterparties::ManualCreator do
  let!(:user) { create :user, :with_account }
  let!(:bank) { user.accounts.first.bank }

  let(:params) do
    {
      payment_method: 'ach',
      account_number: '123456789',
      routing_number: '987654321',
      name: 'Cool Beans Beanbag Co.',
      context: 'transfer',
      account_type: 'checking'
    }
  end

  subject { described_class.new(params: params, user: user) }

  describe '#process' do
    before { allow(Bank).to receive(:all).and_return ([bank]) }

    it 'doesnt attempt to create keys if the counterparty cant be saved' do
      expect_any_instance_of(Counterparty).to receive(
        :save
      ).and_return Counterparty.new
      expect(subject).to_not receive(:create_key_for)
      subject.process
    end

    it 'attempts to create keys for the bank client' do
      expect(subject).to receive(:create_key_for).with(bank)
      subject.process
    end

    it 'upserts to HT if keys are present' do
      expect_any_instance_of(HiddenTemple::Counterparty).to receive(:upsert)
      expect_any_instance_of(
        Vault::Interfaces::Treasury::Counterparty
      ).to receive(:create).and_return(
        Vault::Responses::TreasuryPrime.new(
          OpenStruct.new(
            { status: 200, body: { id: SecureRandom.hex }.to_json }
          )
        )
      )
      subject.process
    end

    it 'destroys the counterparty created if it cant be registered upstream' do
      expect_any_instance_of(
        Vault::Interfaces::Treasury::Counterparty
      ).to receive(:create).and_return Vault::Responses::TreasuryPrime.new(
                                    OpenStruct.new(
                                      { status: 500, body: {}.to_json }
                                    )
                                  )
      expect_any_instance_of(Counterparty).to receive(:destroy)
      subject.process
    end

    context 'with multiple banks' do
      let!(:bank2) { create(:bank, bank_client: 'miser') }
      before { allow(Bank).to receive(:all).and_return ([bank, bank2]) }

      it 'attempts to create keys for each bank client' do
        expect(subject).to receive(:create_key_for).with(bank)
        expect(subject).to receive(:create_key_for).with(bank2)
        subject.process
      end
    end

    context 'for a check counterparty', :focus do
      let(:name) { 'Cool Beans Beanbag Co.' }
      let(:account_address) do
        build :address,
              street_line_1: '123 Jellybean Lane',
              street_line_2: 'Ste 45',
              city: 'Bagton',
              state: 'MA',
              postal_code: '54321'
      end
      let(:params) do
        {
          payment_method: 'check',
          name: name,
          context: 'paysomeone',
          account_address: account_address
        }
      end

      it 'creates the counterparty with the right params' do
        VCR.use_cassette('lob/deliverable_address') do
          expect(subject.process).to be true
          expect(subject.counterparty).to have_attributes(
            account_id: nil,
            payment_method: 'check',
            creator: user,
            name: 'Cool Beans Beanbag Co.',
            name_on_account: 'Cool Beans Beanbag Co.',
            context: 'paysomeone',
            mask: nil,
            account_type: 'not applicable',
            bank_name: nil,
            bank_street_line_1: nil,
            bank_street_line_2: nil,
            bank_city: nil,
            bank_state: nil,
            bank_postal_code: nil,
            street_line_1: account_address.street_line_1,
            street_line_2: account_address.street_line_2,
            city: account_address.city,
            state: account_address.state,
            postal_code: account_address.postal_code
          )
        end
      end

      it 'does not attempt to create external keys' do
        VCR.use_cassette('lob/deliverable_address') do
          subject.process
          expect(subject).to_not receive(:create_key_for)
        end
      end

      context 'with an unusable address' do
        let(:account_address) do
          build :address,
                street_line_1: nil,
                city: 'Bagton',
                state: 'MA',
                postal_code: '54321'
        end

        it 'does not create the counterparty' do
          expect { subject.process }.to_not(change { Counterparty.count })
          expect(subject.errors).to eq(
            [{ 'address' => 'Please enter a complete, valid address.' }]
          )
        end
      end

      context 'with a blank name' do
        let(:name) { ' ' }
        it 'does not create the counterparty' do
          VCR.use_cassette('lob/deliverable_address') do
            expect { subject.process }.to_not(change { Counterparty.count })
            expect(subject.errors).to eq(
              [
                {
                  'name' =>
                    'Please enter the name of the person or company you are paying.'
                }
              ]
            )
          end
        end
      end
    end
  end

  describe '#params_for_type' do
    context 'ach transfer' do
      it 'returns the expected set of params' do
        expect(subject.params_for_type).to eq(
          {
            name_on_account: 'Cool Beans Beanbag Co.',
            account_number: '123456789',
            routing_number: '987654321',
            account_type: 'checking',
            payment_method: 'ach'
          }
        )
      end
    end

    context 'internal ach' do
      let(:params) do
        {
          account_id: user.main_account.id,
          payment_method: 'ach',
          account_number: '123456789',
          routing_number: '987654321',
          name: 'Annas Account',
          context: 'internal',
          account_type: 'checking'
        }
      end

      it 'returns the expected params' do
        expect(subject.params_for_type).to eq(
          {
            name_on_account: 'Annas Account',
            account_number: '123456789',
            routing_number: '987654321',
            account_type: 'checking',
            payment_method: 'ach'
          }
        )
      end
    end

    context 'wire transfer' do
      let(:bank_address) do
        build :address,
              street_line_1: '1 Finance St',
              street_line_2: nil,
              city: 'Bankersville',
              state: 'CA',
              postal_code: '90210'
      end

      let(:account_address) do
        build :address,
              street_line_1: '123 Jellybean Lane',
              street_line_2: 'Ste 45',
              city: 'Bagton',
              state: 'MA',
              postal_code: '54321'
      end

      let(:params) do
        {
          payment_method: 'wire',
          account_number: '123456789',
          routing_number: '987654321',
          name: 'Cool Beans Beanbag Co.',
          context: 'transfer',
          account_type: 'checking',
          bank_address: {
            street_line_1: bank_address.street_line_1,
            street_line_2: nil,
            city: bank_address.city,
            state: bank_address.state,
            postal_code: bank_address.postal_code
          },
          account_address: {
            street_line_1: account_address.street_line_1,
            street_line_2: account_address.street_line_2,
            city: account_address.city,
            state: account_address.state,
            postal_code: account_address.postal_code
          },
          bank_name: 'Capital Two'
        }
      end

      it 'returns the expected params' do
        expect(subject.params_for_type).to eq(
          {
            name_on_account: 'Cool Beans Beanbag Co.',
            account_number: '123456789',
            routing_number: '987654321',
            account_address: account_address,
            bank_address: bank_address,
            bank_name: 'Capital Two',
            payment_method: 'wire'
          }
        )
      end
    end

    context 'check transfer' do
      let(:account_address) do
        build :address,
              street_line_1: '123 Jellybean Lane',
              street_line_2: 'Ste 45',
              city: 'Bagton',
              state: 'MA',
              postal_code: '54321'
      end

      let(:params) do
        {
          payment_method: 'check',
          name: 'Cool Beans Beanbag Co.',
          context: 'paysomeone',
          account_address: {
            street_line_1: account_address.street_line_1,
            street_line_2: account_address.street_line_2,
            city: account_address.city,
            state: account_address.state,
            postal_code: account_address.postal_code
          }
        }
      end

      it 'returns the expected params' do
        expect(subject.params_for_type).to eq(
          {
            name_on_account: 'Cool Beans Beanbag Co.',
            account_address: account_address,
            payment_method: 'check'
          }
        )
      end
    end
  end
end
