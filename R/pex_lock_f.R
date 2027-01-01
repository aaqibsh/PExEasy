# Password-locked model files (item 251) -----------------------------------------
#
# A locked file is JSON that holds a model file encrypted: AES-256-GCM, with a
# key derived from the password by PBKDF2 with HMAC-SHA-256, as the browser's
# WebCrypto does it, so that files locked in the app open in R and the other
# way round. The app locks and opens them in the browser (pex-app.js) and
# never sends the password to R. R uses the openssl package for the cipher
# and PExEasy's compiled PBKDF2 (src/pex_crypto.cpp) for the key. The text
# that marks a locked file is also the cipher's additional data, so a file of
# another kind or version cannot pass for one.

.pex_lock_marker <- "PExEasy locked model 1"
.pex_lock_iterations <- 600000L
# The most a file may ask for, so that a file made to ask for many cannot make
# each try of a password take minutes (D417).
.pex_lock_max_iterations <- 2000000L

# The packages that locking and opening need in R; the web version's browser
# does both itself.
.pex_lock_need <- function(fn) {
  if (isTRUE(getOption("pexeasy.web"))) {
    stop(fn, "(): in the web version, the browser locks and opens locked files.",
         call. = FALSE)
  }
  .pex_need("jsonlite", fn)
  .pex_need("openssl", fn)
}

# A password as UTF-8 bytes; to lock, at least 8 characters.
.pex_lock_password <- function(password, fn, lock) {
  if (!is.character(password) || length(password) != 1L || is.na(password) ||
      !nzchar(password)) {
    stop(fn, "(): 'password' must be one piece of text.", call. = FALSE)
  }
  password <- enc2utf8(password)
  if (lock && nchar(password, type = "chars") < 8L) {
    stop(fn, "(): the password must have at least 8 characters.", call. = FALSE)
  }
  charToRaw(password)
}

# Base64 on one line, as the browser's btoa() writes it.
.pex_lock_b64 <- function(x) gsub("[\r\n]", "", jsonlite::base64_enc(x))

# Whether text is a locked file: its first key names it.
.pex_is_locked <- function(text) {
  is.character(text) && length(text) == 1L && !is.na(text) &&
    grepl("^\\s*\\{\\s*\"pexeasy_locked\"\\s*:", substr(text, 1L, 200L), perl = TRUE)
}

# The locked file of `text` (a model file's JSON) with `password`.
.pex_lock <- function(text, password, fn, iterations = .pex_lock_iterations) {
  pw <- .pex_lock_password(password, fn, lock = TRUE)
  salt <- getExportedValue("openssl", "rand_bytes")(16L)
  iv <- getExportedValue("openssl", "rand_bytes")(12L)
  key <- pex_pbkdf2_sha256_cpp(pw, salt, iterations, 32L)
  enc <- getExportedValue("openssl", "aes_gcm_encrypt")
  ct <- enc(charToRaw(enc2utf8(text)), key = key, iv = iv, aad = charToRaw(.pex_lock_marker))
  # WebCrypto's order: the cipher text, then its 16-byte tag.
  data <- c(as.raw(ct), attr(ct, "tag"))
  paste0("{\"pexeasy_locked\": \"", .pex_lock_marker, "\", \"cipher\": \"AES-256-GCM\", ",
         "\"kdf\": \"PBKDF2-SHA256\", \"iterations\": ", iterations, ", \"salt\": \"",
         .pex_lock_b64(salt), "\", \"iv\": \"", .pex_lock_b64(iv), "\", \"data\": \"",
         .pex_lock_b64(data), "\"}")
}

# The model file's JSON in a locked file `text`, opened with `password`.
.pex_unlock <- function(text, password, fn) {
  x <- tryCatch(jsonlite::parse_json(text), error = function(e) NULL)
  field <- function(nm) {
    v <- x[[nm]]
    if (is.character(v) && length(v) == 1L && !is.na(v)) v else ""
  }
  it <- x[["iterations"]]
  known <- is.list(x) && identical(field("pexeasy_locked"), .pex_lock_marker) &&
    identical(field("cipher"), "AES-256-GCM") && identical(field("kdf"), "PBKDF2-SHA256") &&
    is.numeric(it) && length(it) == 1L && is.finite(it) && it >= 1 &&
    it <= .pex_lock_max_iterations &&
    it == round(it)
  if (!known) {
    stop(fn, "(): this locked file is damaged, or of a kind this version of PExEasy does ",
         "not know.", call. = FALSE)
  }
  if (is.null(password)) {
    stop(fn, "(): this file is locked with a password: give it as 'password'.", call. = FALSE)
  }
  pw <- .pex_lock_password(password, fn, lock = FALSE)
  dec64 <- function(nm) tryCatch(jsonlite::base64_dec(field(nm)), error = function(e) raw(0))
  salt <- dec64("salt")
  iv <- dec64("iv")
  data <- dec64("data")
  n <- length(data)
  if (length(salt) < 8L || length(iv) != 12L || n <= 16L) {
    stop(fn, "(): this locked file is damaged.", call. = FALSE)
  }
  key <- pex_pbkdf2_sha256_cpp(pw, salt, as.integer(it), 32L)
  dec <- getExportedValue("openssl", "aes_gcm_decrypt")
  plain <- tryCatch(dec(data[seq_len(n - 16L)], key = key, iv = iv, tag = data[(n - 15L):n],
                        aad = charToRaw(.pex_lock_marker)), error = function(e) NULL)
  if (is.null(plain)) {
    stop(fn, "(): the password is wrong, or the file was changed.", call. = FALSE)
  }
  out <- rawToChar(plain)
  Encoding(out) <- "UTF-8"
  out
}
