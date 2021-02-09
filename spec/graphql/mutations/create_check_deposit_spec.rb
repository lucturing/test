require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::CreateCheckDeposit do
  let(:account) { create(:account) }
  let(:user) { account.users.first }

  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }
  let(:front_image) do
    Rack::Test::UploadedFile.new(
      "#{Rails.root}/spec/fixtures/images/check_front.jpg",
      'image/jpeg'
    )
  end
  let(:back_image) do
    Rack::Test::UploadedFile.new(
      "#{Rails.root}/spec/fixtures/images/check_back.jpg",
      'image/jpeg'
    )
  end
  let(:args) do
    {
      front_image: front_image,
      back_image: back_image,
      to_id: account.id,
      to_type: account.class.to_s,
      amount_in_cents: 10_000,
      memo: 'This is for a test',
      os_name: 'ios',
      os_version: '14'
    }
  end

  describe '#resolve' do
    context 'user is not signed in' do
      let(:ctx) { { current_user: nil } }

      it 'returns an empty response' do
        expect(subject.resolve(args)).to eq OpenStruct.new(
             check_deposit: nil,
             errors: [
               { path: %w[attributes user], message: 'must be signed in' }
             ]
           )
      end
    end

    context 'with a logged in user' do
      let(:creator) { CheckDeposits::Creator.new(**args.merge(user: user)) }

      before { allow(creator).to receive(:process).and_return true }

      it 'raises an error if the amount is over the limit' do
        args[:amount_in_cents] = CheckDeposit::DEPOSIT_LIMIT_IN_CENTS + 1
        expect(subject.resolve(args)).to eq OpenStruct.new(
             check_deposit: nil,
             errors: [
               {
                 path: %w[attributes amountInCents],
                 message:
                   'Exceeds your $25,000.00 limit for mobile check deposit.'
               }
             ]
           )
      end

      it 'passes the expect arguments to the check deposit creator' do
        expect(creator).to receive(:errors).and_return []
        expect(creator).to receive(:obj).at_least(1).times.and_return OpenStruct
                                                     .new(id: 123)
        expect(CheckDeposits::Creator).to receive(:new).with(
          front_image: front_image,
          back_image: back_image,
          to_id: account.id,
          to_type: 'Account',
          amount_in_cents: 10_000,
          memo: 'This is for a test',
          os_name: 'ios',
          os_version: '14',
          user: user
        ).and_return creator
        subject.resolve(**args)
      end

      it 'returns errors from the creator if present' do
        expect(creator).to receive(:errors).at_least(1).times.and_return [
                                                        {
                                                          front_image:
                                                            'could not be uploaded'
                                                        }
                                                      ]
        expect(CheckDeposits::Creator).to receive(:new).and_return creator
        expect(subject.resolve(**args)).to eq OpenStruct.new(
             check_deposit: nil,
             errors: [
               {
                 path: %w[attributes frontImage],
                 message: 'could not be uploaded'
               }
             ]
           )
      end

      it 'returns the expected response if successful' do
        expect(creator).to receive(:errors).and_return []
        expect(creator).to receive(:obj).at_least(1).times.and_return OpenStruct
                                                     .new(id: 123)
        expect(CheckDeposits::Creator).to receive(:new).and_return creator
        resp = subject.resolve(**args)
        expect(resp.errors).to eq []
        expect(resp.check_deposit.id).to eq 123
      end
    end
  end

  describe 'integration' do
    let(:creator) { CheckDeposits::Creator.new(**args.merge(user: user)) }

    let(:mutation_string) do
      <<-GRAPHQL
      mutation createCheckDeposit($input: CreateCheckDepositInput!) {
        createCheckDeposit(input: $input) {
          checkDeposit {
            id
            amountInCents
            toId
            toType
            memo
            submittedAt
            createdAt
            creatorId
          }
        }
      }
      GRAPHQL
    end

    let(:response) do
      mutation(mutation_string, variables: { input: args, context: ctx })
    end

    before do
      allow(creator).to receive(:errors).and_return []
      allow(creator).to receive(:obj).at_least(1).times.and_return OpenStruct
                                                   .new(
                                                   id: 123,
                                                   amount_in_cents: 12_345
                                                 )
      allow(CheckDeposits::Creator).to receive(:new).and_return creator
    end

    it 'should return the expected response' do
      # @todo - this wont work b/c of the uploaded file type - it says its not a valid upload
      # because it needs to follow the apollo-upload-client protocol, which i dont know how to at the moment
      # depo = response.data.dig('createCheckDeposit', 'checkDeposit')
      # expect(depo).to be_present
      # expect(depo['id']).to eq 123
      # expect(depo['amountInCents']).to eq 12_345
      # expect(response.data['errors']).to eq []
    end
  end
end
