class Admin::ConversationsController < AdminController
  before_action :require_admin

  def index
    @filter = params[:filter] || 'mine'
    @conversations =
      if @filter == 'mine'
          @filter = 'mine'
          Conversation.where(assigned_admin_id: current_admin.id)
        elsif @filter == 'all'
          @filter = 'all'
          Conversation.all
        else
          @filter = 'unassigned'
          Conversation.where(assigned_admin_id: nil)
        end.for_helpdesk
        .includes(:comments)
        .order(created_at: :desc)
  end

  def show
    @conversation = Conversation.find(params[:id])
    respond_to do |format|
      format.js do
        data = @conversation.attributes
        data['comments'] = []
        @conversation
          .comments
          .order(created_at: :desc)
          .map do |comment|
            data['comments'] << {
              body: comment.body,
              firstName: comment.creator&.first_name
            }
          end
        data['currentAdminId'] = current_admin.id
        render json: data.to_json
      end
      format.html do
        # render view
      end
    end
  end

  def update
    conversation = Conversation.find(params[:id])
    if conversation.assigned_admin_id.present?
      if conversation.assigned_admin_id != current_admin.id
        respond_to do |format|
          format.js { render json: { ok: true, conversation: conversation } }
          format.html do
            redirect_to admin_conversations_path,
                        alert:
                          "Conversation ##{
                            conversation.id
                          } could not be updated by you."
          end
        end
      end
    else
      conversation.update(assigned_admin_id: params[:assigned_admin_id])
      respond_to do |format|
        format.js { render json: { ok: true, conversation: conversation } }
        format.html do
          redirect_to admin_conversation_path(conversation),
                      notice:
                        "Conversation ##{conversation.id} has been updated."
        end
      end
    end
  end
end
