# == Schema Information
#
# Table name: message_digests
#
#  id            :bigint           not null, primary key
#  comment_ids   :text             default([]), not null, is an Array
#  deliver_after :datetime         not null
#  delivered_at  :datetime
#  scope         :string           default("user")
#  created_at    :datetime         not null
#  updated_at    :datetime         not null
#  user_id       :integer          not null
#
# Indexes
#
#  index_message_digests_on_deliver_after_and_delivered_at  (deliver_after,delivered_at)
#  index_message_digests_on_scope                           (scope)
#  index_message_digests_on_user_id                         (user_id)
#

require 'rails_helper'

RSpec.describe MessageDigest, type: :model do
  describe '.ready_to_deliver' do
    let!(:digest_to_deliver) do
      create(:message_digest, deliver_after: 1.minute.ago)
    end
    let!(:digest_not_to_deliver) { create(:message_digest) }

    it 'returns digests that are ready for delivery' do
      expect(described_class.ready_to_deliver.to_a).to eq [digest_to_deliver]
    end
  end

  describe '#comments' do
    let!(:comment) { create(:comment) }
    let!(:comment2) { create(:comment, conversation: comment.conversation) }
    let(:message_digest) do
      build(:message_digest, comment_ids: [comment.id, comment2.id].map(&:to_s))
    end

    it 'returns the comments for the digest' do
      expect(message_digest.comments.to_a).to match_array [comment, comment2]
    end
  end

  describe '#deliver' do
    let(:comment) { create(:comment) }
    let(:digest) { create(:message_digest, comment_ids: [comment.id]) }

    context 'user scope' do
      it 'calls to the message mailer' do
        mailer_obj = MessageMailer.message_digest(digest: digest)
        expect(mailer_obj).to receive(:deliver)
        expect(MessageMailer).to receive(:message_digest).with(
          digest: digest
        ).and_return mailer_obj
        digest.deliver
      end

      it 'doesnt send the mailer if its already been delivered' do
        digest.update(delivered_at: 1.day.ago)
        expect(MessageMailer).to_not receive(:message_digest)
        expect(digest.deliver).to eq false
      end

      it 'doesnt send the mailer if there are no comments' do
        comment.destroy
        expect(digest.comments.empty?).to eq true
        expect(MessageMailer).to_not receive(:message_digest)
        expect(digest.deliver).to eq false
      end
    end

    context 'admin scope' do
      let(:digest) do
        create(:message_digest, comment_ids: [comment.id], scope: 'admin')
      end
      it 'calls to the message mailer' do
        mailer_obj = MessageMailer.admin_message_digest(digest: digest)
        expect(mailer_obj).to receive(:deliver)
        expect(MessageMailer).to receive(:admin_message_digest).with(
          digest: digest
        ).and_return mailer_obj
        digest.deliver
      end

      it 'doesnt send the mailer if its already been delivered' do
        digest.update(delivered_at: 1.day.ago)
        expect(MessageMailer).to_not receive(:admin_message_digest)
        expect(digest.deliver).to eq false
      end

      it 'doesnt send the mailer if there are no comments' do
        comment.destroy
        expect(digest.comments.empty?).to eq true
        expect(MessageMailer).to_not receive(:admin_message_digest)
        expect(digest.deliver).to eq false
      end
    end
  end
end
