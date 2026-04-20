import dataPreferences from '@ohos.data.preferences';
import { ValueType } from '@kit.ArkData';

export class PreferencesUtil {
  private static preferences: dataPreferences.Preferences;
  private static instance: PreferencesUtil;
  private static context: Context;

  static async getInstance(context: Context): Promise<PreferencesUtil> {
    PreferencesUtil.context = context;
    if (!PreferencesUtil.instance) {
      PreferencesUtil.instance = new PreferencesUtil();
    }
    
    // 每次都重新获取 preferences，确保虚拟机重启后能正确获取
    try {
      PreferencesUtil.preferences = await dataPreferences.getPreferences(context, 'lost_and_found');
    } catch (e) {
      console.error('Failed to get preferences', e);
    }
    
    return PreferencesUtil.instance;
  }

  async putString(key: string, value: string): Promise<void> {
    try {
      await PreferencesUtil.preferences.put(key, value);
      await PreferencesUtil.preferences.flush();
      console.log(`Successfully saved ${key} to preferences`);
    } catch (e) {
      console.error(`Failed to save ${key} to preferences`, e);
    }
  }

  async getString(key: string, defaultValue: string = ''): Promise<string> {
    return await PreferencesUtil.preferences.get(key, defaultValue) as string;
  }

  async putBoolean(key: string, value: boolean): Promise<void> {
    try {
      await PreferencesUtil.preferences.put(key, value);
      await PreferencesUtil.preferences.flush();
      console.log(`Successfully saved ${key} boolean to preferences`);
    } catch (e) {
      console.error(`Failed to save ${key} boolean to preferences`, e);
    }
  }

  async put(key: string, value: ValueType): Promise<void> {
    try {
      await PreferencesUtil.preferences.put(key, value);
      await PreferencesUtil.preferences.flush();
      console.log(`Successfully saved ${key} to preferences`);
    } catch (e) {
      console.error(`Failed to save ${key} to preferences`, e);
    }
  }

  async getBoolean(key: string, defaultValue: boolean = false): Promise<boolean> {
    return await PreferencesUtil.preferences.get(key, defaultValue) as boolean;
  }

  async putArray<T>(key: string, value: Array<T>): Promise<void> {
    try {
      await PreferencesUtil.preferences.put(key, JSON.stringify(value));
      await PreferencesUtil.preferences.flush();
      console.log(`Successfully saved ${key} array to preferences`);
    } catch (e) {
      console.error(`Failed to save ${key} array to preferences`, e);
    }
  }

  async getArray<T>(key: string, defaultValue: Array<T> = []): Promise<Array<T>> {
    const str = await PreferencesUtil.preferences.get(key, '[]') as string;
    try {
      return JSON.parse(str) as Array<T>;
    } catch {
      return defaultValue;
    }
  }

  async clear(): Promise<void> {
    await PreferencesUtil.preferences.clear();
    await PreferencesUtil.preferences.flush();
  }
}