/* SPDX-FileCopyrightText: 2011-2022 Blender Foundation
 *
 * SPDX-License-Identifier: Apache-2.0 */

#include "integrator/denoiser.h"

#include "device/device.h"

#include "integrator/denoiser_oidn.h"
#include "session/buffers.h"

#include "util/log.h"
#include "util/openimagedenoise.h"
#include "util/progress.h"

CCL_NAMESPACE_BEGIN

DenoiseParams get_effective_denoise_params(Device *denoiser_device,
                                           Device *cpu_fallback_device,
                                           const DenoiseParams &params,
                                           const GraphicsInteropDevice & /*interop_device*/,
                                           Device *&single_denoiser_device)
{
  DCHECK(params.use);

  single_denoiser_device = (denoiser_device->info.type == DEVICE_CPU) ? denoiser_device :
                                                                        cpu_fallback_device;

  /* The only available denoiser is OpenImageDenoise on the CPU. */
  DenoiseParams effective_denoise_params = params;
  effective_denoise_params.type = DENOISER_OPENIMAGEDENOISE;
  effective_denoise_params.use_gpu = false;
  effective_denoise_params.upscale_factor = 1.0f;

  return effective_denoise_params;
}

unique_ptr<Denoiser> Denoiser::create(Device *denoiser_device,
                                      Device *cpu_fallback_device,
                                      const DenoiseParams &params,
                                      const GraphicsInteropDevice &interop_device)
{
  Device *single_denoiser_device;
  const DenoiseParams effective_denoiser_params = get_effective_denoise_params(
      denoiser_device, cpu_fallback_device, params, interop_device, single_denoiser_device);

  if (!openimagedenoise_supported()) {
    return nullptr;
  }

  return make_unique<OIDNDenoiser>(single_denoiser_device, effective_denoiser_params);
}

bool Denoiser::is_device_supported(DenoiserType /*type*/, const DeviceInfo & /*info*/)
{
  /* No GPU denoisers are available. */
  return false;
}

DenoiserType Denoiser::automatic_viewport_denoiser_type(const DeviceInfo & /*info*/)
{
#ifdef WITH_OPENIMAGEDENOISE
  if (openimagedenoise_supported()) {
    return DENOISER_OPENIMAGEDENOISE;
  }
#endif

  return DENOISER_NONE;
}

Denoiser::Denoiser(Device *denoiser_device, const DenoiseParams &params)
    : denoiser_device_(denoiser_device), denoise_kernels_are_loaded_(false), params_(params)
{
  DCHECK(denoiser_device_);
  DCHECK(params.use);
}

void Denoiser::set_params(const DenoiseParams &params)
{
  DCHECK_EQ(params.type, params_.type);

  if (params.type == params_.type) {
    params_ = params;
  }
  else {
    LOG_ERROR << "Attempt to change denoiser type.";
  }
}

const DenoiseParams &Denoiser::get_params() const
{
  return params_;
}

bool Denoiser::load_kernels(Progress *progress)
{
  /* If we have successfully loaded kernels once, then there is no need to repeat this again. */
  if (denoise_kernels_are_loaded_) {
    return denoise_kernels_are_loaded_;
  }

  if (progress) {
    progress->set_status("Loading denoising kernels (may take a few minutes the first time)");
  }

  if (!denoiser_device_) {
    set_error("No device available to denoise on");
    return false;
  }

  /* Only need denoising feature, everything else is unused. */
  if (!denoiser_device_->load_kernels(KERNEL_FEATURE_DENOISING)) {
    string message = denoiser_device_->error_message();
    if (message.empty()) {
      message = "Failed loading denoising kernel, see console for errors";
    }
    set_error(message);
    return false;
  }

  LOG_DEBUG << "Will denoise on " << denoiser_device_->info.description << " ("
            << denoiser_device_->info.id << ")";

  denoise_kernels_are_loaded_ = true;
  return true;
}

Device *Denoiser::get_denoiser_device() const
{
  return denoiser_device_;
}

CCL_NAMESPACE_END
