# Dipakai ketika request valid secara format, tetapi bertabrakan dengan
# state data yang sudah ada (mis. jadwal ruangan bentrok).
class ConflictError < DomainError
end
