require 'rails_helper'

describe Mutations::MarkConversationRead do
  let!(:user) { create(:user) }
  let!(:partner) { create(:user) }
  let!(:relationship) do
    Relationship.create_couple(user: user, partner: partner)
  end
  let!(:conversation) { create(:conversation) }
  let!(:user_conversation) do
    create(:user_conversation, user: user, conversation: conversation)
  end
  let!(:partner_conversation) do
    create(:user_conversation, user: user, conversation: conversation)
  end
  let!(:comment) do
    create(:comment, conversation: conversation, creator: user, body: 'hi')
  end

  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }
  let(:resolve) { subject.resolve(id: conversation.id) }

  describe '#resolve' do
    context 'without an authenticated user' do
      let(:ctx) { {} }

      it 'returns an error response' do
        expect(resolve).to eq nil
      end
    end

    context 'with an authenticated user' do
      it 'returns the conversation' do
        response = resolve
        expect(response.conversation.id).to eq conversation.id
      end

      it 'creates a read receipt for the current user for the comment' do
        expect { resolve }.to change(CommentReadReceipt, :count).by(1)
        expect(comment.comment_read_receipts.count).to eq 1
        expect(comment.comment_read_receipts.last.user_id).to eq user.id
        expect(comment.comment_read_receipts.last.read_at).to_not eq nil
      end

      it 'creates a read receipt for the current user if their partner also read it' do
        comment.comment_read_receipts.create(
          user: partner, read_at: Time.now.utc
        )
        expect { resolve }.to change(CommentReadReceipt, :count).by(1)
        comment.reload
        expect(comment.comment_read_receipts.pluck(:user_id)).to match_array(
          [user.id, partner.id]
        )
      end
    end
  end
end
