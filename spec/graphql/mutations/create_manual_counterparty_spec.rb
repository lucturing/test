require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::CreateManualCounterparty do
  let(:account) { create(:account) }
  let!(:user) { account.users.first }
  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  let(:an) { '5756847' }
  let(:rn) { '100100011' }

  let(:params) do
    {
      payment_method: 'wire',
      name: 'Bojangles',
      routing_number: rn,
      account_number: an,
      account_id: account.id,
      bank_name: 'CatCoin Bank',
      address: {
        street_line_1: '456 Wow St.',
        street_line_2: 'Floor 1',
        city: 'Alabamer',
        state: 'AK',
        postal_code: '09876'
      }
    }
  end

  let(:treasury_success) do
    allow_any_instance_of(Bank).to receive_message_chain(
      :vault_client,
      :counterparty_api,
      :create
    ).and_return(OpenStruct.new(data: OpenStruct.new(id: 'cp_123')))
  end
  let(:treasury_failure) do
    allow_any_instance_of(Bank).to receive_message_chain(
      :vault_client,
      :counterparty_api,
      :create
    ).and_return OpenStruct.new(data: OpenStruct.new(id: ''))
  end

  describe '#resolve' do
    it 'requires arguments' do
      expect { subject.resolve }.to raise_error ArgumentError
      treasury_success
      expect { subject.resolve(**params) }.to_not raise_error
    end

    it 'returns an error response if the user isnt signed in' do
      response =
        described_class
          .new(object: nil, field: nil, context: {})
          .resolve(**params)
      expect(response.counterparty).to eq nil
      expect(response.errors).to eq [
           { path: %w[attributes user], message: 'must be signed in' }
         ]
    end

    it 'returns the expected error for a bad email' do
      r = subject.resolve(**params.merge(email: 'badbad.com'))
      expect(r.counterparty).to eq nil
      expect(r.errors).to eq [
           { path: %w[attributes email], message: 'Email must be valid' }
         ]
    end

    it 'returns the expected error for a bad account number' do
      r = subject.resolve(**params.merge(account_number: ''))
      expect(r.counterparty).to eq nil
      expect(r.errors).to eq [
           {
             path: %w[attributes accountNumber],
             message: 'Please enter an account number.'
           }
         ]
    end

    it 'returns the expected error for a missing routing number' do
      r = subject.resolve(**params.merge(routing_number: ''))
      expect(r.counterparty).to eq nil
      expect(r.errors).to eq [
           {
             path: %w[attributes routingNumber],
             message: 'Please enter a routing number.'
           }
         ]
    end

    it 'returns the expected error for a bad routing number' do
      r = subject.resolve(**params.merge(routing_number: '123123'))
      expect(r.counterparty).to eq nil
      expect(r.errors).to eq [
           {
             path: %w[attributes routingNumber],
             message:
               'Your routing number must be a 9 digit number provided by your bank.'
           }
         ]
    end

    context 'ach' do
      context 'with a valid response from Treasury' do
        before { treasury_success }

        it 'returns the counterparties with expected attributes' do
          response = subject.resolve(**params)
          expect(response.errors).to eq []
          c = response.counterparty
          expect(c.persisted?).to be true
          expect(c.mask).to eq an.last(4)
          expect(c.external_keys.last.token).to eq 'cp_123'
          expect(c.name).to eq params[:name]
          expect(c.context).to eq PaySomeone::Query::CONTEXT
          expect(c.account_type).to eq 'checking'
        end
      end

      context 'with an invalid response from Treasury' do
        before { treasury_failure }

        it 'returns the eror' do
          response = subject.resolve(**params)
          expect(response.counterparty).to eq nil
          expect(response.errors).to eq [
               {
                 path: %w[attributes name],
                 message: 'Could not be registered. Please try again later.'
               }
             ]
        end
      end
    end

    context 'check' do
      let(:params) do
        {
          payment_method: 'check',
          name: 'Billy Bojangles',
          account_id: account.id,
          address: {
            street_line_1: '456 Wow St.',
            street_line_2: 'Floor 1',
            city: 'Alabamer',
            state: 'AK',
            postal_code: '09876'
          }
        }
      end

      it 'returns the counterparties with expected attributes' do
        VCR.use_cassette('lob/deliverable_address') do
          response = subject.resolve(**params)
          expect(response.errors).to eq []
          c = response.counterparty
          expect(c.persisted?).to be true
          expect(c.external_keys).to be_blank
          expect(c.context).to eq PaySomeone::Query::CONTEXT
          expect(c.account_type).to eq 'not applicable'
        end
      end
    end
  end

  context 'wire' do
    let(:params) do
      {
        payment_method: 'wire',
        name: 'Bojangles',
        routing_number: rn,
        account_number: an,
        account_id: account.id,
        bank_address: {
          street_line_1: '123 Finance St.',
          city: 'Chicago',
          state: 'IL',
          postal_code: '60652'
        },
        address: {
          street_line_1: '456 Wow St.',
          street_line_2: 'Floor 1',
          city: 'Alabamer',
          state: 'AK',
          postal_code: '09876'
        }
      }
    end

    context 'with a valid response from Treasury' do
      before { treasury_success }

      it 'returns the counterparties with expected attributes' do
        response = subject.resolve(**params)
        expect(response.errors).to eq []
        c = response.counterparty

        expect(c).to have_attributes(
          persisted?: true,
          mask: an.last(4),
          external_keys:
            a_collection_containing_exactly(
              an_object_having_attributes(
                client: account.bank.bank_client,
                token: 'cp_123'
              )
            ),
          name: params[:name],
          context: PaySomeone::Query::CONTEXT,
          account_type: 'checking'
        )
      end
    end

    context 'with an invalid response from Treasury' do
      before { treasury_failure }

      it 'returns the error' do
        response = subject.resolve(**params)
        expect(response.counterparty).to eq nil
        expect(response.errors).to eq [
             {
               path: %w[attributes name],
               message: 'Could not be registered. Please try again later.'
             }
           ]
      end
    end
  end

  describe 'integration' do
    let(:mutation_string) { <<-GRAPHQL }
      mutation createManualCounterparty($input: CreateManualCounterpartyInput!) {
        createManualCounterparty(input: $input) {
          counterparty {
            id
            accountType
            zetaContext
            creator {
              id
            }
            email
            mask
            name
            usable
            bankName
             address {
              streetLine1
              streetLine2
              city
              state
              postalCode
            }
            bankAddress {
              streetLine1
              streetLine2
              city
              state
              postalCode
            }
          }
        }
      }
      GRAPHQL

    let(:response) do
      mutation(mutation_string, variables: { input: params }, context: ctx)
    end

    before { treasury_success }

    it 'should return the expected response' do
      cp = response.data.dig('createManualCounterparty', 'counterparty')
      expect(cp['id']).to_not eq nil
      expect(cp['name']).to eq 'Bojangles'
      expect(cp['accountType']).to eq 'checking'
      expect(cp['mask']).to eq an.last(4)
      expect(cp['creator']['id']).to eq user.id.to_s
      expect(cp['usable']).to eq true
      expect(cp['bankName']).to eq 'CatCoin Bank'
      expect(cp['address']).to eq(
        'city' => 'Alabamer',
        'postalCode' => '09876',
        'state' => 'AK',
        'streetLine1' => '456 Wow St.',
        'streetLine2' => 'Floor 1'
      )
      expect(cp['bankAddress']).to eq(
        'streetLine1' => nil,
        'streetLine2' => nil,
        'city' => nil,
        'state' => nil,
        'postalCode' => nil
      )
      expect(cp['zetaContext']).to eq PaySomeone::Query::CONTEXT
    end
  end
end
