require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::EditBillInfo do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:partner) { account.users.last }
  let!(:relationship) do
    Relationship.create_couple(user: user, partner: partner)
  end
  let(:bill_info) { relationship.bill_info }

  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  describe '#resolve' do
    context 'without an authenticated user' do
      let(:ctx) { {} }

      it 'returns an error response' do
        expect(subject.resolve(id: bill_info.id)).to eq OpenStruct.new(
             bill_info: nil,
             account: nil,
             errors: [
               { path: %w[attributes user], message: 'must be signed in' }
             ]
           )
      end
    end

    context 'with an authenticated user' do
      it 'returns successfully if no attributes are passed' do
        expect(subject.resolve(id: bill_info.id)).to eq OpenStruct.new(
             bill_info: bill_info, errors: [], account: account
           )
      end

      context 'updating shared split data' do
        it 'updates the contribution amounts' do
          expect(
            bill_info.shared_split_data.map { |segment| segment['percentage'] }
          ).to eq [50, 50]
          new_state = bill_info.shared_split_data
          new_state[0]['percentage'] = 100
          new_state[1]['percentage'] = 100
          subject.resolve(
            id: bill_info.id, shared_split_data: new_state.to_json
          )
          expect(bill_info.reload.shared_split_data).to eq new_state
        end
      end

      context 'updating data' do
        it 'updates the budgeted amounts and bill target' do
          expect(account.bill_reserve_target_in_cents).to eq 0
          expect(bill_info.data).to eq BillInfo::INITIAL_STATE
          new_state = BillInfo::INITIAL_STATE
          new_state[0]['amountInCents'] = 3500
          new_state[1]['amountInCents'] = 10_000
          subject.resolve(id: bill_info.id, data: new_state.to_json)
          expect(bill_info.reload.data).to eq new_state
          expect(account.reload.bill_reserve_target_in_cents).to eq 13_500
        end
      end
    end
  end

  describe 'integration' do
    let(:mutation_string) do
      <<-GRAPHQL
      mutation editBillInfo($input: EditBillInfoInput!) {
        editBillInfo(input: $input) {
          billInfo {
            id
            data {
              name
              amountInCents
            }
            sharedSplitData {
              userId
              percentage
            }
          }
          errors {
            path
            message
          }
        }
      }
      GRAPHQL
    end
    let(:new_state) do
      [
        { 'name' => 'Rent/Mortgage', 'amountInCents' => 200_000 },
        { 'name' => 'Credit Card', 'amountInCents' => 0 },
        { 'name' => 'Utilities', 'amountInCents' => 35_000 },
        { 'name' => 'Everything Else', 'amountInCents' => 0 },
        { 'name' => 'Candy', 'amountInCents' => 125_000 }
      ].to_json
    end

    let(:new_split) do
      [
        { 'userId' => user.id.to_s, 'percentage' => 73 },
        { 'userId' => partner.id.to_s, 'percentage' => 27 }
      ].to_json
    end

    let(:response) do
      mutation(
        mutation_string,
        variables: {
          input: {
            id: bill_info.id, data: new_state, shared_split_data: new_split
          }
        },
        context: ctx
      )
    end

    it 'should return the expected response' do
      bi = response.data.dig('editBillInfo', 'billInfo')
      errors = response.data.dig('editBillInfo', 'errors')
      expect(errors).to_not be_present
      expect(bi).to be_present
      expect(bi['id']).to eq bill_info.id.to_s
      expect(bi['data']).to eq [
           { 'name' => 'Rent/Mortgage', 'amountInCents' => 200_000 },
           { 'name' => 'Credit Card', 'amountInCents' => 0 },
           { 'name' => 'Utilities', 'amountInCents' => 35_000 },
           { 'name' => 'Everything Else', 'amountInCents' => 0 },
           { 'name' => 'Candy', 'amountInCents' => 125_000 }
         ]
      expect(bi['sharedSplitData']).to eq [
           { 'userId' => user.id.to_s, 'percentage' => 73 },
           { 'userId' => partner.id.to_s, 'percentage' => 27 }
         ]
    end
  end
end
