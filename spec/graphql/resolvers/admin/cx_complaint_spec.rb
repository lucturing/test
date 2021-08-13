require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::Admin::CxComplaint do
  let(:admin) { create(:admin) }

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
    create(:cx_complaint, creator_id: admin.id, conversation_id: brian_convo.id)
  end

  let!(:linus_complaint) do
    create(:cx_complaint, creator_id: admin.id, conversation_id: linus_convo.id)
  end

  let!(:brick_complaint) do
    create(:cx_complaint, creator_id: admin.id, conversation_id: brick_convo.id)
  end

  let!(:user_complaint1) do
    brian_complaint.user_complaints.create(
      user_id: brian.id,
      cx_complaint_id: brian_complaint.id
    )
  end

  let!(:user_complaint2) do
    linus_complaint.user_complaints.create(
      user_id: linus.id,
      cx_complaint_id: linus_complaint.id
    )
  end

  let!(:user_complaint3) do
    brick_complaint.user_complaints.create(
      user_id: brick.id,
      cx_complaint_id: brick_complaint.id
    )
  end

  let(:context) { { current_admin: admin } }
  let(:subject) do
    described_class.new(object: nil, context: context, field: nil)
  end

  describe '#resolve' do
    it 'requires arguments' do
      expect { subject.resolve }.to raise_error ArgumentError
      expect { subject.resolve(id: brick_complaint.id) }.to_not raise_error
    end

    context 'without an authenticated admin' do
      let(:context) { { current_admin: nil } }
      it 'returns an empty response' do
        expect(subject.resolve(id: 1234)).to eq nil
      end
    end

    context 'with an authenticated admin' do
      it 'returns nil if the record cannot be found' do
        expect(subject.resolve(id: 1_293_283_293)).to eq nil
      end
    end
  end
end
