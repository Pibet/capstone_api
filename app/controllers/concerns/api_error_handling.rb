# Error handler terpusat: satu-satunya tempat yang mengubah exception /
# domain failure menjadi error contract JSON.
#
# Bentuk kontrak (sama untuk semua negative case):
#   { "error": { "code": "...", "message": "...", "details": { ... } } }
module ApiErrorHandling
  extend ActiveSupport::Concern

  included do
    rescue_from ActiveRecord::RecordNotFound, with: :render_not_found
    rescue_from ActiveRecord::RecordInvalid, with: :render_validation_failed
    rescue_from ActiveRecord::RecordNotDestroyed, with: :render_not_destroyed
    rescue_from ActiveRecord::RecordNotUnique, with: :render_not_unique
    rescue_from ActionController::ParameterMissing, with: :render_bad_request
    rescue_from ConflictError, with: :render_conflict
  end

  private

  def render_error(status:, code:, message:, details: {})
    render json: { error: { code: code, message: message, details: details } }, status: status
  end

  def render_not_found(_exception)
    # Pesan sengaja generik: tidak menyebut model/id agar tidak membocorkan informasi.
    render_error(status: :not_found, code: "not_found", message: "Resource tidak ditemukan")
  end

  def render_validation_failed(exception)
    render_error(
      status: :unprocessable_entity,
      code: "validation_failed",
      message: "Data tidak valid",
      details: exception.record.errors.to_hash
    )
  end

  def render_not_destroyed(exception)
    render_error(
      status: :conflict,
      code: "conflict",
      message: "Resource masih digunakan oleh data lain",
      details: exception.record.errors.to_hash
    )
  end

  def render_not_unique(_exception)
    render_error(status: :conflict, code: "conflict", message: "Data duplikat dengan data yang sudah ada")
  end

  def render_bad_request(exception)
    render_error(
      status: :bad_request,
      code: "bad_request",
      message: "Parameter wajib tidak dikirim",
      details: { exception.param => [ "wajib dikirim" ] }
    )
  end

  def render_conflict(exception)
    render_error(status: :conflict, code: "conflict", message: exception.message, details: exception.details)
  end
end
