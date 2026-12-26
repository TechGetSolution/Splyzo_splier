package com.example.splyzo_supplier

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.location.Geocoder
import android.location.Location
import android.location.LocationListener
import android.location.LocationManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.Locale

/// Splyzo supplier location channel: permission, current GPS location
/// (delivery boy ki live location ke liye),
/// reverse geocode (area ka naam) aur settings kholna.
/// Koi extra library nahi, sirf Android ke apne LocationManager/Geocoder.
class MainActivity : FlutterActivity() {
    private val channelName = "com.splyzo.supplier/location"
    private val permissionRequestCode = 4101
    private var pendingResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "checkPermission" -> result.success(permissionStatus())
                    "requestAndFetch" -> requestAndFetch(result)
                    "fetchCurrent" -> fetchCurrent(result)
                    "openAppSettings" -> {
                        startActivity(
                            Intent(
                                Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                                Uri.fromParts("package", packageName, null)
                            )
                        )
                        result.success(null)
                    }
                    "getString" -> {
                        val key = call.argument<String>("key") ?: ""
                        result.success(
                            getSharedPreferences("splyzo_settings", MODE_PRIVATE)
                                .getString(key, null)
                        )
                    }
                    "setString" -> {
                        val key = call.argument<String>("key") ?: ""
                        val value = call.argument<String>("value") ?: ""
                        getSharedPreferences("splyzo_settings", MODE_PRIVATE)
                            .edit().putString(key, value).apply()
                        result.success(null)
                    }
                    "openLocationSettings" -> {
                        startActivity(Intent(Settings.ACTION_LOCATION_SOURCE_SETTINGS))
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun hasPermission(): Boolean =
        checkSelfPermission(Manifest.permission.ACCESS_FINE_LOCATION) ==
            PackageManager.PERMISSION_GRANTED ||
            checkSelfPermission(Manifest.permission.ACCESS_COARSE_LOCATION) ==
            PackageManager.PERMISSION_GRANTED

    private fun locationServiceOn(): Boolean {
        val lm = getSystemService(LOCATION_SERVICE) as LocationManager
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            lm.isLocationEnabled
        } else {
            lm.isProviderEnabled(LocationManager.GPS_PROVIDER) ||
                lm.isProviderEnabled(LocationManager.NETWORK_PROVIDER)
        }
    }

    private fun permissionStatus(): String {
        if (!locationServiceOn()) return "serviceOff"
        if (hasPermission()) return "granted"
        val prefs = getSharedPreferences("splyzo_location", MODE_PRIVATE)
        if (prefs.getBoolean("asked", false) &&
            !shouldShowRequestPermissionRationale(
                Manifest.permission.ACCESS_FINE_LOCATION
            )
        ) {
            return "deniedForever"
        }
        return "denied"
    }

    private fun requestAndFetch(result: MethodChannel.Result) {
        if (!locationServiceOn()) {
            result.success(mapOf("status" to "serviceOff"))
            return
        }
        if (hasPermission()) {
            fetchCurrent(result)
            return
        }
        if (permissionStatus() == "deniedForever") {
            result.success(mapOf("status" to "deniedForever"))
            return
        }
        pendingResult = result
        getSharedPreferences("splyzo_location", MODE_PRIVATE)
            .edit().putBoolean("asked", true).apply()
        requestPermissions(
            arrayOf(
                Manifest.permission.ACCESS_FINE_LOCATION,
                Manifest.permission.ACCESS_COARSE_LOCATION
            ),
            permissionRequestCode
        )
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode != permissionRequestCode) return
        val result = pendingResult ?: return
        pendingResult = null
        if (hasPermission()) {
            fetchCurrent(result)
        } else {
            result.success(mapOf("status" to permissionStatus()))
        }
    }

    private fun fetchCurrent(result: MethodChannel.Result) {
        if (!locationServiceOn()) {
            result.success(mapOf("status" to "serviceOff"))
            return
        }
        if (!hasPermission()) {
            result.success(mapOf("status" to permissionStatus()))
            return
        }
        val lm = getSystemService(LOCATION_SERVICE) as LocationManager
        var best: Location? = null
        for (provider in listOf(
            LocationManager.GPS_PROVIDER,
            LocationManager.NETWORK_PROVIDER,
            LocationManager.PASSIVE_PROVIDER
        )) {
            try {
                val loc = lm.getLastKnownLocation(provider)
                if (loc != null && (best == null || loc.time > best.time)) best = loc
            } catch (_: Exception) {
            }
        }
        val freshEnough = best != null &&
            System.currentTimeMillis() - best.time < 5 * 60 * 1000
        if (freshEnough) {
            replyWithLocation(result, best!!)
            return
        }
        var replied = false
        val handler = Handler(Looper.getMainLooper())
        val listener = object : LocationListener {
            override fun onLocationChanged(location: Location) {
                if (replied) return
                replied = true
                try {
                    lm.removeUpdates(this)
                } catch (_: Exception) {
                }
                replyWithLocation(result, location)
            }

            @Deprecated("Deprecated in Java")
            override fun onStatusChanged(provider: String?, status: Int, extras: Bundle?) {
            }

            override fun onProviderEnabled(provider: String) {}
            override fun onProviderDisabled(provider: String) {}
        }
        var requested = false
        for (provider in listOf(
            LocationManager.GPS_PROVIDER,
            LocationManager.NETWORK_PROVIDER
        )) {
            try {
                if (lm.isProviderEnabled(provider)) {
                    lm.requestLocationUpdates(
                        provider, 0L, 0f, listener, Looper.getMainLooper()
                    )
                    requested = true
                }
            } catch (_: Exception) {
            }
        }
        if (!requested) {
            if (best != null) replyWithLocation(result, best)
            else result.success(mapOf("status" to "unavailable"))
            return
        }
        handler.postDelayed({
            if (!replied) {
                replied = true
                try {
                    lm.removeUpdates(listener)
                } catch (_: Exception) {
                }
                if (best != null) replyWithLocation(result, best)
                else result.success(mapOf("status" to "unavailable"))
            }
        }, 15000)
    }

    private fun replyWithLocation(result: MethodChannel.Result, loc: Location) {
        Thread {
            var label = ""
            try {
                val geocoder = Geocoder(this, Locale.getDefault())
                @Suppress("DEPRECATION")
                val addresses = geocoder.getFromLocation(loc.latitude, loc.longitude, 1)
                if (!addresses.isNullOrEmpty()) {
                    val a = addresses[0]
                    val parts = listOfNotNull(
                        a.subLocality?.takeIf { it.isNotBlank() },
                        a.locality?.takeIf { it.isNotBlank() }
                    )
                    label = if (parts.isNotEmpty()) parts.joinToString(", ")
                    else a.featureName ?: ""
                }
            } catch (_: Exception) {
            }
            Handler(Looper.getMainLooper()).post {
                result.success(
                    mapOf(
                        "status" to "granted",
                        "latitude" to loc.latitude,
                        "longitude" to loc.longitude,
                        "label" to label
                    )
                )
            }
        }.start()
    }
}
