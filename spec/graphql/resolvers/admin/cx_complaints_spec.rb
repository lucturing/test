require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::Admin::CxComplaints do
  let(:admin) { create(:admin) }
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let!(:convo) { create(:conversation) }
  let!(:user_convo) { convo.user_conversations.create(user: user) }

  let!(:complaint) { create(:cx_complaint, user_ids: [user.id]) }

  let(:context) { { current_admin: admin } }
  let(:subject) do
    described_class.new(object: nil, context: context, field: nil)
  end

  describe '#resolve' do
    context 'without an authenticated admin' do
      let(:context) { { current_admin: nil } }
      it 'returns an empty response' do
        expect(subject.resolve).to eq nil
      end
    end

    context 'with an authenticated admin' do
      it 'returns all cx_complaints with no search filter present' do
        expect(subject.resolve).to eq CxComplaint.all
      end

      context 'fuzzy search' do
        it 'finds cx_complaints that match by PfmUser#first_name' do
          user.pfm_user.update(first_name: 'bob')

          expect(subject.resolve(search: 'Bo')).to eq([complaint])
        end
      end
    end
  end
end
