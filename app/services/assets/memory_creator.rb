module Assets
  class MemoryCreator
    attr_reader :asset, :errors

    def initialize(asset:)
      @asset = asset
      @errors = []
    end

    def convo
      return @convo if @convo
      @convo = Conversation.find_by(source: asset.parent)
      return @convo if @convo

      @convo =
        Conversation.create(
          source: asset.parent,
          chat_enabled: true,
          subject: asset.parent.name,
          helpdesk: false,
          code: Conversation::GENERAL_CODE
        )
    end

    def process
      unless asset.parent
        @errors << { 'parent' => 'Must be present to create a memory for it' }
      end

      unless asset.parent.is_a?(Tran)
        @errors << { 'parent' => 'Must be transaction' }
      end

      unless convo.persisted?
        @errors << { 'conversation' => convo.errors.full_messages }
      end

      asset
        .parent
        .account
        .users
        .map do |participant|
          unless convo.user_conversations.exists?(user: participant)
            convo.user_conversations.create(user: participant)
          end
        end

      comment =
        convo.comments.create(
          body: '',
          creator: asset.creator,
          conversation: convo,
          asset_key: asset&.key,
          asset_type: asset&.format,
          comment_type: 'memory',
          asset: asset
        )

      comment.comment_read_receipts.create(
        user_id: asset.creator.id,
        read_at: Time.current
      )
      set_short_url
    end

    def set_short_url
      cdn_url = asset.cdn_url(width: 1000, height: 1000)
      asset.update(
        cdn_short_url: ShortIo::Shortener.new(url: cdn_url).short_url
      )
    end
  end
end
