require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::Admin::CxComplaints do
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
    create(
      :cx_complaint,
      creator: admin,
      conversation_id: brian_convo.id,
      requester_id: brian.id
    )
  end

  let!(:linus_complaint) do
    create(
      :cx_complaint,
      creator: admin,
      conversation_id: linus_convo.id,
      requester_id: linus.id
    )
  end

  let!(:brick_complaint) do
    create(
      :cx_complaint,
      creator: admin,
      conversation_id: brick_convo.id,
      requester_id: brick.id
    )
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
    context 'without an authenticated admin' do
      let(:context) { { current_admin: nil } }
      it 'returns an empty response' do
        expect(subject.resolve).to eq OpenStruct.new(
             complaints: ::CxComplaint.none,
             page_count: 1
           )
      end
    end

    context 'with an authenticated admin' do
      it 'returns all cx_complaints with no search filter present' do
        r = subject.resolve
        expect(r.complaints.reverse).to eq ::CxComplaint.all
        expect(r.page_count).to eq 1
      end

      it 'returns an empty array if search critera doesnt match anything' do
        expect(subject.resolve(search: 'fajrfioserfj')).to eq OpenStruct.new(
             complaints: ::CxComplaint.none,
             page_count: 1
           )
      end

      it 'returns complaints for a given user if user_id present' do
        expect(subject.resolve(user_id: brick.id)).to eq OpenStruct.new(
             complaints: brick.cx_complaints,
             page_count: 1
           )
      end

      context 'fuzzy search' do
        it 'finds cx_complaints that match by PfmUser#first_name' do
          r = subject.resolve(search: 'Brian')
          expect(r.complaints).to contain_exactly brian_complaint
          expect(r.page_count).to eq 1
        end

        it 'finds cx_complaints that match by PfmUser#last_name' do
          r = subject.resolve(search: 'linus')
          expect(r.complaints).to contain_exactly linus_complaint
          expect(r.page_count).to eq 1
        end

        it 'finds cx_complaints that match by PfmUser#email' do
          r = subject.resolve(search: 'brick@channel5news')
          expect(r.complaints).to contain_exactly brick_complaint
          expect(r.page_count).to eq 1
        end
      end

      context 'with filtering' do
        it 'returns only complaints where the status is resolved' do
          brian_complaint.update(status: 'resolved')
          expect(subject.resolve(filter: 'resolved')).to eq OpenStruct.new(
               complaints: [brian_complaint],
               page_count: 1
             )
        end

        it 'returns only complaints where the status is unresolved' do
          brick_complaint.update(status: 'pending')
          expect(subject.resolve(filter: 'unresolved')).to eq OpenStruct.new(
               complaints: [brick_complaint],
               page_count: 1
             )
        end

        it 'returns only complaints where the status is unresolved' do
          brian_complaint.update(status: 'resolved')
          brick_complaint.update(status: 'pending')
          expect(subject.resolve(filter: 'all')).to eq OpenStruct.new(
               complaints: [brick_complaint, brian_complaint, linus_complaint],
               page_count: 1
             )
        end
      end
    end
  end
end
