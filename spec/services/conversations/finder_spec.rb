require 'rails_helper'

RSpec.describe Conversations::Finder do
  let!(:pfm_user) do
    create(
      :pfm_user,
      first_name: 'robert',
      last_name: 'california',
      email: 'bob@bob.bob'
    )
  end

  let!(:a_second_pfm_user) do
    create(
      :pfm_user,
      first_name: 'jerry',
      last_name: 'springer',
      email: 'jerry@aol.com'
    )
  end
  let!(:user) { create(:user, pfm_user: pfm_user) }
  let!(:jerry) { create(:user, pfm_user: a_second_pfm_user) }

  let(:support_code) { ::Conversation::SUPPORT_CODE }

  let!(:bobs_convo) do
    create(:conversation, helpdesk: true, code: support_code)
  end

  let!(:bobs_other_convo) do
    create(:conversation, helpdesk: true, code: support_code)
  end

  let!(:jerrys_convo) do
    create(:conversation, helpdesk: true, code: support_code)
  end

  let!(:user_convo) { bobs_convo.user_conversations.create(user: user) }
  let!(:another_user_convo) do
    bobs_other_convo.user_conversations.create(user: user)
  end
  let!(:jerrys_user_convo) do
    jerrys_convo.user_conversations.create(user: jerry)
  end

  let!(:wheee_convo) do
    create(:conversation, helpdesk: true, code: support_code, subject: 'wheee')
  end

  let!(:convo) do
    create(:conversation, helpdesk: true, code: support_code, subject: 'hi')
  end

  let!(:convo2) do
    create(:conversation, helpdesk: true, code: support_code, subject: 'hey')
  end

  let!(:convo3) do
    create(:conversation, helpdesk: true, code: support_code, subject: 'sup')
  end

  let(:convos) { ::Conversation.where(code: support_code) }

  let(:finder_args) do
    { search_criteria: 'conversation: wheee', convos: convos }
  end

  let(:finder) { described_class.new(**finder_args) }

  describe '#strip_criteria' do
    it 'removes the search prefix and returns the string to plain string' do
      criteria = finder.strip_criteria('conversation')
      expect(criteria).to eq 'wheee'
    end
  end

  describe '#search' do
    context 'conversation search' do
      it 'returns conversations with a subject, label or sublabel of wheee' do
        expect(finder.search).to eq [wheee_convo]
      end

      it 'returns the conversations where subject, label or sublabel have an h' do
        finder_args.update(search_criteria: 'conversation: h')
        expect(finder.search).to eq [wheee_convo, convo, convo2]
      end

      it 'returns an empty collection if search criteria cannot be matched' do
        finder_args.update(search_criteria: 'conversation: spaghetti')
        expect(finder.search).to eq []
      end
    end

    context 'user search' do
      it 'returns the conversations associated with the user query bob' do
        finder_args.update(search_criteria: 'user: bob')
        expect(finder.search).to eq [bobs_convo, bobs_other_convo]
      end

      it 'returns conversations with a first name, last name, or email that matches robert' do
        finder_args.update(search_criteria: 'user: robert')
        expect(finder.search).to eq [bobs_convo, bobs_other_convo]
      end

      it 'returns conversations with a first name, last name, or email that matches california' do
        finder_args.update(search_criteria: 'user: california')
        expect(finder.search).to eq [bobs_convo, bobs_other_convo]
      end

      it 'returns an empty collection if search criteria cannot be matched' do
        finder_args.update(search_criteria: 'user: spaghet')
        expect(finder.search).to eq []
      end
    end
  end
end
