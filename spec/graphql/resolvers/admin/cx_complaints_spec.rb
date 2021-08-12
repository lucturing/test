require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::Admin::CxComplaints do
  let(:admin) { create(:admin) }
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:partner) { account.users.last }

  let!(:brian) do
    create :user,
           pfm_user:
             create(
               :pfm_user,
               first_name: 'brian',
               last_name: 'fantana',
               email: 'brian@channel5newsteam.com'
             )
  end

  let!(:linus) do
    create :user,
           pfm_user:
             create(
               :pfm_user,
               first_name: 'linus',
               last_name: 'torvalds',
               email: 'linus@thekernel.org'
             )
  end

  let!(:brick) do
    create :user,
           pfm_user:
             create(
               :pfm_user,
               first_name: 'brick',
               last_name: 'tamlin',
               email: 'brick@channel5newsteam.com'
             )
  end

  let!(:convo) { create(:conversation) }
  let!(:convo2) { create(:conversation) }
  let!(:convo3) { create(:conversation) }
  let!(:brian_convo) { convo.user_conversations.create(user: brian) }
  let!(:linus_convo) { convo2.user_conversations.create(user: linus) }
  let!(:brick_convo) { convo3.user_conversations.create(user: brick) }

  let!(:brian_complaint) do
    create(
      :cx_complaint,
      creator_id: admin.id,
      conversation_id: brian_convo.id,
      user_id: brian.id
    )
  end

  let!(:linus_complaint) do
    create(
      :cx_complaint,
      creator_id: admin.id,
      conversation_id: linus_convo.id,
      user_id: linus.id
    )
  end

  let!(:brick_complaint) do
    create(
      :cx_complaint,
      creator_id: admin.id,
      conversation_id: brick_convo.id,
      user_id: brick.id
    )
  end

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

      it 'returns all cx_complaints if it cannot find cx_complaints for search criteria' do
        expect(subject.resolve(search: 'fjeisofrhu')).to eq CxComplaint.all
      end

      context 'fuzzy search' do
        it 'finds cx_complaints that match by PfmUser#first_name' do
          expect(subject.resolve(search: 'Brian')).to eq [brian_complaint]
        end

        it 'finds cx_complaints that match by PfmUser#last_name' do
          expect(subject.resolve(search: 'linus')).to eq [linus_complaint]
        end

        it 'finds cx_complaints that match by PfmUser#email' do
          expect(subject.resolve(search: 'brick@channel5news')).to eq [
               brick_complaint
             ]
        end
      end
    end
  end
end
